(define-constant err-not-found (err u201))
(define-constant err-invalid-state (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-disputed (err u204))
(define-constant err-invalid-split (err u205))
(define-constant err-no-arbitrator (err u206))

(define-map disputes
  uint
  {
    escrow-id: uint,
    raised-by: principal,
    reason: (string-utf8 256),
    raised-at: uint,
    status: (string-ascii 20),
    arbitrator: (optional principal),
    buyer-share: uint,
    seller-share: uint,
    resolved-at: (optional uint)
  }
)

(define-map escrow-disputes uint uint)
(define-data-var dispute-counter uint u0)
(define-data-var platform-arbitrators (list 5 principal) (list))

(define-public (register-arbitrator (arbitrator principal))
  (let
    (
      (current-arbitrators (var-get platform-arbitrators))
    )
    (asserts! (< (len current-arbitrators) u5) err-invalid-state)
    (var-set platform-arbitrators (unwrap-panic (as-max-len? (append current-arbitrators arbitrator) u5)))
    (ok true)
  )
)

(define-public (raise-dispute (escrow-id uint) (reason (string-utf8 256)))
  (let
    (
      (dispute-id (+ (var-get dispute-counter) u1))
    )
    (asserts! (is-none (map-get? escrow-disputes escrow-id)) err-already-disputed)
    (map-set disputes dispute-id
      {
        escrow-id: escrow-id,
        raised-by: tx-sender,
        reason: reason,
        raised-at: stacks-block-height,
        status: "pending",
        arbitrator: none,
        buyer-share: u0,
        seller-share: u0,
        resolved-at: none
      }
    )
    (map-set escrow-disputes escrow-id dispute-id)
    (var-set dispute-counter dispute-id)
    (ok dispute-id)
  )
)

(define-public (assign-arbitrator (dispute-id uint) (arbitrator principal))
  (let
    (
      (dispute-data (unwrap! (map-get? disputes dispute-id) err-not-found))
      (arbitrators (var-get platform-arbitrators))
    )
    (asserts! (is-eq (get status dispute-data) "pending") err-invalid-state)
    (asserts! (is-some (index-of arbitrators arbitrator)) err-unauthorized)
    (map-set disputes dispute-id (merge dispute-data { arbitrator: (some arbitrator), status: "assigned" }))
    (ok true)
  )
)

(define-public (resolve-dispute (dispute-id uint) (buyer-percentage uint) (seller-percentage uint))
  (let
    (
      (dispute-data (unwrap! (map-get? disputes dispute-id) err-not-found))
    )
    (asserts! (is-eq (get status dispute-data) "assigned") err-invalid-state)
    (asserts! (is-some (get arbitrator dispute-data)) err-no-arbitrator)
    (asserts! (is-eq tx-sender (unwrap-panic (get arbitrator dispute-data))) err-unauthorized)
    (asserts! (is-eq (+ buyer-percentage seller-percentage) u100) err-invalid-split)
    (map-set disputes dispute-id
      (merge dispute-data 
        { 
          status: "resolved",
          buyer-share: buyer-percentage,
          seller-share: seller-percentage,
          resolved-at: (some stacks-block-height)
        }
      )
    )
    (ok true)
  )
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes dispute-id)
)

(define-read-only (get-escrow-dispute (escrow-id uint))
  (map-get? escrow-disputes escrow-id)
)

(define-read-only (get-arbitrators)
  (var-get platform-arbitrators)
)

(define-read-only (is-arbitrator (principal-check principal))
  (is-some (index-of (var-get platform-arbitrators) principal-check))
)
