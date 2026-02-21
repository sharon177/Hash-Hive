;; hashhive-treasury.clar
;; HashHive Treasury - Holds pooled STX/sBTC rewards.
;; Only the DAO contract can authorize withdrawals.
;; Members deposit STX; rewards are tracked and distributed proportionally.

;; ============================================================
;; Constants
;; ============================================================

(define-constant CONTRACT-OWNER  tx-sender)
(define-constant ERR-OWNER-ONLY  (err u200))
(define-constant ERR-DAO-ONLY    (err u201))
(define-constant ERR-ZERO-AMOUNT (err u202))
(define-constant ERR-TRANSFER    (err u203))
(define-constant ERR-NO-STAKE    (err u204))

;; ============================================================
;; Storage
;; ============================================================

(define-data-var dao-contract (optional principal) none)
(define-data-var total-treasury uint u0)
(define-data-var total-contributions uint u0)

(define-map member-contributions
  { member: principal }
  { deposited: uint, last-deposit-height: uint }
)

;; ============================================================
;; Authorization
;; ============================================================

(define-private (is-dao)
  (match (var-get dao-contract)
    dao (is-eq tx-sender dao)
    false
  )
)

;; ============================================================
;; Admin
;; ============================================================

(define-public (set-dao-contract (dao principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (is-none (var-get dao-contract)) ERR-OWNER-ONLY)
    (var-set dao-contract (some dao))
    (ok true)
  )
)

;; ============================================================
;; Deposit
;; ============================================================

(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (let ((existing (default-to { deposited: u0, last-deposit-height: u0 }
                      (map-get? member-contributions { member: tx-sender }))))
      (map-set member-contributions
        { member: tx-sender }
        { deposited:           (+ (get deposited existing) amount),
          last-deposit-height: block-height }
      )
    )
    (var-set total-contributions (+ (var-get total-contributions) amount))
    (var-set total-treasury      (+ (var-get total-treasury) amount))
    (print { event: "deposit", member: tx-sender, amount: amount, height: block-height })
    (ok true)
  )
)

;; ============================================================
;; DAO-only Withdrawal
;; ============================================================

(define-public (execute-withdrawal (recipient principal) (amount uint))
  (begin
    (asserts! (is-dao) ERR-DAO-ONLY)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set total-treasury (- (var-get total-treasury) amount))
    (print { event: "withdrawal", recipient: recipient, amount: amount, height: block-height })
    (ok true)
  )
)

;; ============================================================
;; Read-only
;; ============================================================

(define-read-only (get-treasury-balance)
  (ok (var-get total-treasury))
)

(define-read-only (get-member-contribution (member principal))
  (ok (default-to { deposited: u0, last-deposit-height: u0 }
        (map-get? member-contributions { member: member })))
)

(define-read-only (get-member-share-pct (member principal))
  (let (
    (contribution (get deposited (default-to { deposited: u0, last-deposit-height: u0 }
                    (map-get? member-contributions { member: member }))))
    (total (var-get total-contributions))
  )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* contribution u10000) total))
    )
  )
)

(define-read-only (get-total-contributions)
  (ok (var-get total-contributions))
)