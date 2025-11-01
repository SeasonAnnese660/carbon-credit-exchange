;; Credit Vault Contract
;; Manages carbon credit issuance, verification, and retirement tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-credit-not-found (err u101))
(define-constant err-already-verified (err u102))
(define-constant err-not-verified (err u103))
(define-constant err-already-retired (err u104))
(define-constant err-not-owner (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-not-issuer (err u108))

;; Verification status constants
(define-constant status-pending u1)
(define-constant status-verified u2)
(define-constant status-rejected u3)
(define-constant status-retired u4)

;; Data Variables
(define-data-var credit-id-nonce uint u0)
(define-data-var total-credits-issued uint u0)
(define-data-var total-credits-retired uint u0)

;; Data Maps
(define-map carbon-credits
  { credit-id: uint }
  {
    issuer: principal,
    owner: principal,
    amount: uint,
    project-name: (string-ascii 100),
    project-location: (string-ascii 100),
    verification-status: uint,
    issued-at: uint,
    verified-at: uint,
    retired-at: uint,
    vintage-year: uint,
    credit-type: (string-ascii 50)
  }
)

(define-map authorized-issuers
  { issuer: principal }
  { authorized: bool, issued-count: uint }
)

(define-map user-balances
  { user: principal }
  { balance: uint }
)

(define-map retirement-records
  { credit-id: uint }
  {
    retired-by: principal,
    retired-at: uint,
    retirement-reason: (string-ascii 200),
    beneficiary: (string-ascii 100)
  }
)

(define-map transfer-history
  { credit-id: uint, sequence: uint }
  {
    from-owner: principal,
    to-owner: principal,
    amount: uint,
    transferred-at: uint,
    price: uint
  }
)

(define-map credit-transfer-count
  { credit-id: uint }
  { count: uint }
)

(define-map credit-metadata
  { credit-id: uint }
  {
    methodology: (string-ascii 100),
    validator: (string-ascii 100),
    certification-body: (string-ascii 100),
    co2-tonnes: uint,
    additional-info: (string-ascii 200)
  }
)

;; Private Functions
(define-private (is-authorized-issuer (issuer principal))
  (default-to false
    (get authorized (map-get? authorized-issuers { issuer: issuer }))
  )
)

(define-private (is-credit-owner (credit-id uint) (caller principal))
  (match (map-get? carbon-credits { credit-id: credit-id })
    credit (is-eq (get owner credit) caller)
    false
  )
)

(define-private (increment-credit-id)
  (let ((current-id (var-get credit-id-nonce)))
    (var-set credit-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (get-transfer-count (credit-id uint))
  (default-to u0
    (get count (map-get? credit-transfer-count { credit-id: credit-id }))
  )
)

(define-private (increment-transfer-count (credit-id uint))
  (let ((current-count (get-transfer-count credit-id)))
    (map-set credit-transfer-count
      { credit-id: credit-id }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

(define-private (update-user-balance (user principal) (amount uint) (is-add bool))
  (let
    (
      (current-balance (default-to u0 (get balance (map-get? user-balances { user: user }))))
      (new-balance (if is-add
                     (+ current-balance amount)
                     (- current-balance amount)))
    )
    (map-set user-balances { user: user } { balance: new-balance })
    (ok new-balance)
  )
)

;; Public Functions

;; Authorize an issuer
(define-public (authorize-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (map-set authorized-issuers
      { issuer: issuer }
      { authorized: true, issued-count: u0 }
    )
    (ok true)
  )
)

;; Revoke issuer authorization
(define-public (revoke-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (map-set authorized-issuers
      { issuer: issuer }
      { authorized: false, issued-count: u0 }
    )
    (ok true)
  )
)

;; Issue new carbon credits
(define-public (issue-credit
    (amount uint)
    (project-name (string-ascii 100))
    (project-location (string-ascii 100))
    (vintage-year uint)
    (credit-type (string-ascii 50))
  )
  (let
    (
      (new-credit-id (increment-credit-id))
      (issuer-data (unwrap! (map-get? authorized-issuers { issuer: tx-sender }) err-not-issuer))
    )
    (asserts! (get authorized issuer-data) err-not-issuer)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set carbon-credits
      { credit-id: new-credit-id }
      {
        issuer: tx-sender,
        owner: tx-sender,
        amount: amount,
        project-name: project-name,
        project-location: project-location,
        verification-status: status-pending,
        issued-at: stacks-block-height,
        verified-at: u0,
        retired-at: u0,
        vintage-year: vintage-year,
        credit-type: credit-type
      }
    )
    
    (map-set authorized-issuers
      { issuer: tx-sender }
      { authorized: true, issued-count: (+ (get issued-count issuer-data) u1) }
    )
    
    (var-set total-credits-issued (+ (var-get total-credits-issued) amount))
    (unwrap! (update-user-balance tx-sender amount true) err-invalid-amount)
    (ok new-credit-id)
  )
)

;; Verify a credit
(define-public (verify-credit (credit-id uint))
  (let
    (
      (credit (unwrap! (map-get? carbon-credits { credit-id: credit-id }) err-credit-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (is-eq (get verification-status credit) status-pending) err-already-verified)
    
    (map-set carbon-credits
      { credit-id: credit-id }
      (merge credit {
        verification-status: status-verified,
        verified-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Transfer credit ownership
(define-public (transfer-credit
    (credit-id uint)
    (new-owner principal)
    (price uint)
  )
  (let
    (
      (credit (unwrap! (map-get? carbon-credits { credit-id: credit-id }) err-credit-not-found))
      (current-owner (get owner credit))
      (credit-amount (get amount credit))
      (sequence (increment-transfer-count credit-id))
    )
    (asserts! (is-eq tx-sender current-owner) err-not-owner)
    (asserts! (is-eq (get verification-status credit) status-verified) err-not-verified)
    (asserts! (not (is-eq (get verification-status credit) status-retired)) err-already-retired)
    
    (map-set transfer-history
      { credit-id: credit-id, sequence: sequence }
      {
        from-owner: current-owner,
        to-owner: new-owner,
        amount: credit-amount,
        transferred-at: stacks-block-height,
        price: price
      }
    )
    
    (map-set carbon-credits
      { credit-id: credit-id }
      (merge credit { owner: new-owner })
    )
    
    (unwrap! (update-user-balance current-owner credit-amount false) err-insufficient-balance)
    (unwrap! (update-user-balance new-owner credit-amount true) err-invalid-amount)
    (ok true)
  )
)

;; Retire carbon credits
(define-public (retire-credit
    (credit-id uint)
    (retirement-reason (string-ascii 200))
    (beneficiary (string-ascii 100))
  )
  (let
    (
      (credit (unwrap! (map-get? carbon-credits { credit-id: credit-id }) err-credit-not-found))
      (credit-amount (get amount credit))
    )
    (asserts! (is-credit-owner credit-id tx-sender) err-not-owner)
    (asserts! (is-eq (get verification-status credit) status-verified) err-not-verified)
    (asserts! (not (is-eq (get verification-status credit) status-retired)) err-already-retired)
    
    (map-set retirement-records
      { credit-id: credit-id }
      {
        retired-by: tx-sender,
        retired-at: stacks-block-height,
        retirement-reason: retirement-reason,
        beneficiary: beneficiary
      }
    )
    
    (map-set carbon-credits
      { credit-id: credit-id }
      (merge credit {
        verification-status: status-retired,
        retired-at: stacks-block-height
      })
    )
    
    (var-set total-credits-retired (+ (var-get total-credits-retired) credit-amount))
    (unwrap! (update-user-balance tx-sender credit-amount false) err-insufficient-balance)
    (ok true)
  )
)

;; Set credit metadata
(define-public (set-credit-metadata
    (credit-id uint)
    (methodology (string-ascii 100))
    (validator (string-ascii 100))
    (certification-body (string-ascii 100))
    (co2-tonnes uint)
    (additional-info (string-ascii 200))
  )
  (begin
    (asserts! (is-credit-owner credit-id tx-sender) err-not-owner)
    (map-set credit-metadata
      { credit-id: credit-id }
      {
        methodology: methodology,
        validator: validator,
        certification-body: certification-body,
        co2-tonnes: co2-tonnes,
        additional-info: additional-info
      }
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get credit information
(define-read-only (get-credit (credit-id uint))
  (map-get? carbon-credits { credit-id: credit-id })
)

;; Get retirement record
(define-read-only (get-retirement-record (credit-id uint))
  (map-get? retirement-records { credit-id: credit-id })
)

;; Get transfer history
(define-read-only (get-transfer-record (credit-id uint) (sequence uint))
  (map-get? transfer-history { credit-id: credit-id, sequence: sequence })
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
  (ok (default-to u0 (get balance (map-get? user-balances { user: user }))))
)

;; Check if issuer is authorized
(define-read-only (check-issuer-authorization (issuer principal))
  (ok (is-authorized-issuer issuer))
)

;; Get credit metadata
(define-read-only (get-credit-metadata (credit-id uint))
  (map-get? credit-metadata { credit-id: credit-id })
)

;; Get total credits issued
(define-read-only (get-total-credits-issued)
  (ok (var-get total-credits-issued))
)

;; Get total credits retired
(define-read-only (get-total-credits-retired)
  (ok (var-get total-credits-retired))
)

;; Get current credit ID
(define-read-only (get-current-credit-id)
  (ok (var-get credit-id-nonce))
)

;; Verify credit ownership
(define-read-only (verify-credit-ownership (credit-id uint) (claimed-owner principal))
  (ok (is-credit-owner credit-id claimed-owner))
)

;; Get issuer stats
(define-read-only (get-issuer-stats (issuer principal))
  (map-get? authorized-issuers { issuer: issuer })
)

;; title: credit-vault
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

