(define-constant err-not-found (err u301))
(define-constant err-unauthorized (err u302))
(define-constant err-invalid-input (err u303))

(define-map user-reputation
  principal
  {
    total-escrows: uint,
    completed-escrows: uint,
    cancelled-escrows: uint,
    disputes-raised: uint,
    disputes-against: uint,
    total-value-completed: uint,
    first-escrow-at: uint,
    last-activity-at: uint
  }
)

(define-map user-roles
  { user: principal, role: (string-ascii 10) }
  { count: uint }
)

(define-public (record-completion (user principal) (role (string-ascii 10)) (escrow-value uint))
  (let
    (
      (current-rep (default-to 
        {
          total-escrows: u0,
          completed-escrows: u0,
          cancelled-escrows: u0,
          disputes-raised: u0,
          disputes-against: u0,
          total-value-completed: u0,
          first-escrow-at: stacks-block-height,
          last-activity-at: stacks-block-height
        }
        (map-get? user-reputation user)
      ))
      (role-key { user: user, role: role })
      (role-count (default-to { count: u0 } (map-get? user-roles role-key)))
    )
    (map-set user-reputation user
      (merge current-rep
        {
          total-escrows: (+ (get total-escrows current-rep) u1),
          completed-escrows: (+ (get completed-escrows current-rep) u1),
          total-value-completed: (+ (get total-value-completed current-rep) escrow-value),
          last-activity-at: stacks-block-height
        }
      )
    )
    (map-set user-roles role-key { count: (+ (get count role-count) u1) })
    (ok true)
  )
)

(define-public (record-cancellation (user principal) (role (string-ascii 10)))
  (let
    (
      (current-rep (default-to 
        {
          total-escrows: u0,
          completed-escrows: u0,
          cancelled-escrows: u0,
          disputes-raised: u0,
          disputes-against: u0,
          total-value-completed: u0,
          first-escrow-at: stacks-block-height,
          last-activity-at: stacks-block-height
        }
        (map-get? user-reputation user)
      ))
    )
    (map-set user-reputation user
      (merge current-rep
        {
          total-escrows: (+ (get total-escrows current-rep) u1),
          cancelled-escrows: (+ (get cancelled-escrows current-rep) u1),
          last-activity-at: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

(define-public (record-dispute (raised-by principal) (against principal))
  (let
    (
      (raiser-rep (default-to 
        {
          total-escrows: u0,
          completed-escrows: u0,
          cancelled-escrows: u0,
          disputes-raised: u0,
          disputes-against: u0,
          total-value-completed: u0,
          first-escrow-at: stacks-block-height,
          last-activity-at: stacks-block-height
        }
        (map-get? user-reputation raised-by)
      ))
      (against-rep (default-to 
        {
          total-escrows: u0,
          completed-escrows: u0,
          cancelled-escrows: u0,
          disputes-raised: u0,
          disputes-against: u0,
          total-value-completed: u0,
          first-escrow-at: stacks-block-height,
          last-activity-at: stacks-block-height
        }
        (map-get? user-reputation against)
      ))
    )
    (map-set user-reputation raised-by
      (merge raiser-rep { disputes-raised: (+ (get disputes-raised raiser-rep) u1) })
    )
    (map-set user-reputation against
      (merge against-rep { disputes-against: (+ (get disputes-against against-rep) u1) })
    )
    (ok true)
  )
)

(define-read-only (get-reputation (user principal))
  (map-get? user-reputation user)
)

(define-read-only (get-role-count (user principal) (role (string-ascii 10)))
  (map-get? user-roles { user: user, role: role })
)

(define-read-only (calculate-reputation-score (user principal))
  (match (map-get? user-reputation user)
    rep-data
      (let
        (
          (completion-rate (if (> (get total-escrows rep-data) u0)
            (/ (* (get completed-escrows rep-data) u100) (get total-escrows rep-data))
            u0
          ))
          (dispute-penalty (+ (get disputes-raised rep-data) (* (get disputes-against rep-data) u2)))
        )
        (ok (if (>= completion-rate dispute-penalty)
          (- completion-rate dispute-penalty)
          u0
        ))
      )
    (ok u0)
  )
)

(define-read-only (is-trusted-user (user principal) (min-score uint))
  (ok (>= (unwrap! (calculate-reputation-score user) (err false)) min-score))
)
