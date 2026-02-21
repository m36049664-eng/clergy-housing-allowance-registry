;; title: clergy_housing_allowance_registry
;; version: 1.0.0
;; summary: Smart contract for Clergy Housing Allowance Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-AMOUNT u400)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map clergy-members
  { clergy-id: principal }
  {
    name: (string-ascii 100),
    organization: (string-ascii 100),
    monthly-allowance: uint,
    registration-height: uint,
    is-active: bool
  }
)

(define-map allowance-distributions
  { distribution-id: uint, clergy-id: principal }
  {
    amount-paid: uint,
    distribution-date: uint,
    notes: (string-ascii 200)
  }
)

(define-data-var next-distribution-id uint u1)
(define-data-var total-clergy-registered uint u0)

(define-public (register-clergy-member
  (clergy-id principal)
  (name (string-ascii 100))
  (organization (string-ascii 100))
  (monthly-allowance uint)
)
  (let ((existing (map-get? clergy-members { clergy-id: clergy-id })))
    (if (is-some existing)
      (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set clergy-members
          { clergy-id: clergy-id }
          {
            name: name,
            organization: organization,
            monthly-allowance: monthly-allowance,
            registration-height: burn-block-height,
            is-active: true
          }
        )
        (var-set total-clergy-registered (+ (var-get total-clergy-registered) u1))
        (ok true)
      )
    )
  )
)

(define-public (update-monthly-allowance
  (clergy-id principal)
  (new-allowance uint)
)
  (let ((member (map-get? clergy-members { clergy-id: clergy-id })))
    (if (is-none member)
      (err ERR-NOT-FOUND)
      (if (< new-allowance u0)
        (err ERR-INVALID-AMOUNT)
        (begin
          (map-set clergy-members
            { clergy-id: clergy-id }
            (merge (unwrap-panic member) { monthly-allowance: new-allowance })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (record-allowance-distribution
  (clergy-id principal)
  (amount-paid uint)
  (notes (string-ascii 200))
)
  (let (
    (member (map-get? clergy-members { clergy-id: clergy-id }))
    (dist-id (var-get next-distribution-id))
  )
    (if (is-none member)
      (err ERR-NOT-FOUND)
      (begin
        (map-set allowance-distributions
          { distribution-id: dist-id, clergy-id: clergy-id }
          {
            amount-paid: amount-paid,
            distribution-date: burn-block-height,
            notes: notes
          }
        )
        (var-set next-distribution-id (+ dist-id u1))
        (ok dist-id)
      )
    )
  )
)

(define-public (deactivate-clergy-member (clergy-id principal))
  (let ((member (map-get? clergy-members { clergy-id: clergy-id })))
    (if (is-none member)
      (err ERR-NOT-FOUND)
      (begin
        (map-set clergy-members
          { clergy-id: clergy-id }
          (merge (unwrap-panic member) { is-active: false })
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-clergy-details (clergy-id principal))
  (map-get? clergy-members { clergy-id: clergy-id })
)

(define-read-only (get-allowance-history
  (clergy-id principal)
  (dist-id uint)
)
  (map-get? allowance-distributions { distribution-id: dist-id, clergy-id: clergy-id })
)

(define-read-only (get-total-registered)
  (var-get total-clergy-registered)
)
