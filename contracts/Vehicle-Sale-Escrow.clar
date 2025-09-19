(define-constant contract-owner tx-sender)

(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-state (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-expired (err u106))

(define-data-var escrow-counter uint u0)

(define-map escrows
  uint
  {
    buyer: principal,
    seller: principal,
    inspector: (optional principal),
    amount: uint,
    vin: (string-ascii 17),
    title-number: (string-ascii 50),
    status: (string-ascii 20),
    created-at: uint,
    expires-at: uint,
    inspection-passed: bool,
    title-transferred: bool,
    funds-deposited: bool
  }
)

(define-map escrow-funds uint uint)

(define-public (create-escrow (seller principal) (inspector (optional principal)) (amount uint) (vin (string-ascii 17)) (title-number (string-ascii 50)) (duration uint))
  (let
    (
      (escrow-id (+ (var-get escrow-counter) u1))
      (expiry (+ stacks-block-height duration))
    )
    (asserts! (> amount u0) err-insufficient-funds)
    (asserts! (> duration u0) err-invalid-state)
    (asserts! (>= (len vin) u17) err-invalid-state)
    (asserts! (>= (len title-number) u5) err-invalid-state)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set escrows escrow-id
      {
        buyer: tx-sender,
        seller: seller,
        inspector: inspector,
        amount: amount,
        vin: vin,
        title-number: title-number,
        status: "active",
        created-at: stacks-block-height,
        expires-at: expiry,
        inspection-passed: false,
        title-transferred: false,
        funds-deposited: true
      }
    )
    
    (map-set escrow-funds escrow-id amount)
    (var-set escrow-counter escrow-id)
    (ok escrow-id)
  )
)

(define-public (confirm-inspection (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows escrow-id) err-not-found))
    )
    (asserts! (is-eq (get status escrow-data) "active") err-invalid-state)
    (asserts! (< stacks-block-height (get expires-at escrow-data)) err-expired)
    (asserts! (or
      (is-eq tx-sender (get buyer escrow-data))
      (is-eq tx-sender (get seller escrow-data))
      (match (get inspector escrow-data)
        some-inspector (is-eq tx-sender some-inspector)
        false
      )
    ) err-unauthorized)
    
    (map-set escrows escrow-id (merge escrow-data { inspection-passed: true }))
    (try! (check-completion escrow-id))
    (ok true)
  )
)

(define-public (confirm-title-transfer (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows escrow-id) err-not-found))
    )
    (asserts! (is-eq (get status escrow-data) "active") err-invalid-state)
    (asserts! (< stacks-block-height (get expires-at escrow-data)) err-expired)
    (asserts! (or
      (is-eq tx-sender (get buyer escrow-data))
      (is-eq tx-sender (get seller escrow-data))
    ) err-unauthorized)
    
    (map-set escrows escrow-id (merge escrow-data { title-transferred: true }))
    (try! (check-completion escrow-id))
    (ok true)
  )
)

(define-private (check-completion (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows escrow-id) err-not-found))
    )
    (if (and (get inspection-passed escrow-data) (get title-transferred escrow-data))
      (complete-escrow escrow-id)
      (ok false)
    )
  )
)

(define-private (complete-escrow (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows escrow-id) err-not-found))
      (amount (unwrap! (map-get? escrow-funds escrow-id) err-not-found))
    )
    (try! (as-contract (stx-transfer? amount tx-sender (get seller escrow-data))))
    (map-set escrows escrow-id (merge escrow-data { status: "completed" }))
    (map-delete escrow-funds escrow-id)
    (ok true)
  )
)

(define-public (cancel-escrow (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows escrow-id) err-not-found))
      (amount (unwrap! (map-get? escrow-funds escrow-id) err-not-found))
    )
    (asserts! (is-eq (get status escrow-data) "active") err-invalid-state)
    (asserts! (or
      (is-eq tx-sender (get buyer escrow-data))
      (is-eq tx-sender (get seller escrow-data))
      (>= stacks-block-height (get expires-at escrow-data))
    ) err-unauthorized)
    
    (try! (as-contract (stx-transfer? amount tx-sender (get buyer escrow-data))))
    (map-set escrows escrow-id (merge escrow-data { status: "cancelled" }))
    (map-delete escrow-funds escrow-id)
    (ok true)
  )
)

(define-public (extend-escrow (escrow-id uint) (additional-blocks uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows escrow-id) err-not-found))
    )
    (asserts! (is-eq (get status escrow-data) "active") err-invalid-state)
    (asserts! (or
      (is-eq tx-sender (get buyer escrow-data))
      (is-eq tx-sender (get seller escrow-data))
    ) err-unauthorized)
    (asserts! (> additional-blocks u0) err-invalid-state)
    
    (map-set escrows escrow-id 
      (merge escrow-data 
        { expires-at: (+ (get expires-at escrow-data) additional-blocks) }
      )
    )
    (ok true)
  )
)

(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows escrow-id)
)

(define-read-only (get-escrow-funds (escrow-id uint))
  (map-get? escrow-funds escrow-id)
)

(define-read-only (get-total-escrows)
  (var-get escrow-counter)
)

(define-read-only (is-escrow-ready (escrow-id uint))
  (match (map-get? escrows escrow-id)
    escrow-data (and (get inspection-passed escrow-data) (get title-transferred escrow-data))
    false
  )
)

(define-read-only (is-escrow-expired (escrow-id uint))
  (match (map-get? escrows escrow-id)
    escrow-data (>= stacks-block-height (get expires-at escrow-data))
    false
  )
)

(define-read-only (get-escrow-status (escrow-id uint))
  (match (map-get? escrows escrow-id)
    escrow-data (get status escrow-data)
    "not-found"
  )
)
