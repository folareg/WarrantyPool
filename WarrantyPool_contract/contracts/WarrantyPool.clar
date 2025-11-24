;; title: WarrantyPool
;; version: 1.0.0
;; summary: A warranty claim payment pool that secures tokenized funds
;; description: A low-priority pool for warranty claim payments, securing tokenized funds
;; that are released only when a product failure is confirmed by authorized validators.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-claim-already-processed (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-claim-not-confirmed (err u107))

;; data vars
;;
(define-data-var pool-balance uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var claim-counter uint u0)

;; data maps
;;
;; Store warranty products registered in the system
(define-map products
  { product-id: uint }
  {
    manufacturer: principal,
    warranty-amount: uint,
    is-active: bool
  }
)

;; Store warranty claims submitted by customers
(define-map warranty-claims
  { claim-id: uint }
  {
    product-id: uint,
    claimant: principal,
    claim-amount: uint,
    description: (string-ascii 256),
    is-confirmed: bool,
    is-paid: bool,
    validator: (optional principal)
  }
)

;; Track authorized validators who can confirm product failures
(define-map validators
  { validator: principal }
  { is-authorized: bool }
)

;; Track customer deposits into the pool
(define-map customer-contributions
  { contributor: principal }
  { total-contributed: uint }
)

;; public functions
;;

;; Add funds to the warranty pool
(define-public (deposit-to-pool (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set pool-balance (+ (var-get pool-balance) amount))

    ;; Update contributor tracking
    (match (map-get? customer-contributions { contributor: tx-sender })
      existing-contribution
        (map-set customer-contributions
          { contributor: tx-sender }
          { total-contributed: (+ (get total-contributed existing-contribution) amount) }
        )
      (map-set customer-contributions
        { contributor: tx-sender }
        { total-contributed: amount }
      )
    )
    (ok amount)
  )
)

;; Register a new product with warranty coverage
(define-public (register-product (product-id uint) (warranty-amount uint))
  (let
    (
      (existing-product (map-get? products { product-id: product-id }))
    )
    (asserts! (is-none existing-product) err-already-exists)
    (asserts! (> warranty-amount u0) err-invalid-amount)

    (map-set products
      { product-id: product-id }
      {
        manufacturer: tx-sender,
        warranty-amount: warranty-amount,
        is-active: true
      }
    )
    (ok product-id)
  )
)

;; Deactivate a product warranty
(define-public (deactivate-product (product-id uint))
  (let
    (
      (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get manufacturer product)) err-unauthorized)

    (map-set products
      { product-id: product-id }
      (merge product { is-active: false })
    )
    (ok true)
  )
)

;; Submit a warranty claim for a product failure
(define-public (submit-claim (product-id uint) (claim-amount uint) (description (string-ascii 256)))
  (let
    (
      (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
      (new-claim-id (+ (var-get claim-counter) u1))
    )
    (asserts! (get is-active product) err-not-found)
    (asserts! (<= claim-amount (get warranty-amount product)) err-invalid-amount)
    (asserts! (> claim-amount u0) err-invalid-amount)

    (map-set warranty-claims
      { claim-id: new-claim-id }
      {
        product-id: product-id,
        claimant: tx-sender,
        claim-amount: claim-amount,
        description: description,
        is-confirmed: false,
        is-paid: false,
        validator: none
      }
    )

    (var-set claim-counter new-claim-id)
    (ok new-claim-id)
  )
)

;; Validator confirms a product failure claim
(define-public (confirm-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? warranty-claims { claim-id: claim-id }) err-not-found))
      (validator-info (unwrap! (map-get? validators { validator: tx-sender }) err-unauthorized))
    )
    (asserts! (get is-authorized validator-info) err-unauthorized)
    (asserts! (not (get is-confirmed claim)) err-claim-already-processed)
    (asserts! (not (get is-paid claim)) err-claim-already-processed)

    (map-set warranty-claims
      { claim-id: claim-id }
      (merge claim {
        is-confirmed: true,
        validator: (some tx-sender)
      })
    )
    (ok true)
  )
)

;; Release payment for a confirmed warranty claim
(define-public (release-payment (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? warranty-claims { claim-id: claim-id }) err-not-found))
      (claim-amount (get claim-amount claim))
      (claimant (get claimant claim))
    )
    (asserts! (get is-confirmed claim) err-claim-not-confirmed)
    (asserts! (not (get is-paid claim)) err-claim-already-processed)
    (asserts! (>= (var-get pool-balance) claim-amount) err-insufficient-funds)

    ;; Transfer funds from contract to claimant
    (try! (as-contract (stx-transfer? claim-amount tx-sender claimant)))

    ;; Update state
    (var-set pool-balance (- (var-get pool-balance) claim-amount))
    (var-set total-claims-paid (+ (var-get total-claims-paid) claim-amount))

    (map-set warranty-claims
      { claim-id: claim-id }
      (merge claim { is-paid: true })
    )
    (ok claim-amount)
  )
)

;; Add or update a validator's authorization status
(define-public (set-validator (validator principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set validators
      { validator: validator }
      { is-authorized: authorized }
    )
    (ok true)
  )
)

;; Owner emergency withdrawal function
(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get pool-balance)) err-insufficient-funds)

    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set pool-balance (- (var-get pool-balance) amount))
    (ok amount)
  )
)

;; read only functions
;;

;; Get the current pool balance
(define-read-only (get-pool-balance)
  (ok (var-get pool-balance))
)

;; Get total claims paid out
(define-read-only (get-total-claims-paid)
  (ok (var-get total-claims-paid))
)

;; Get product information
(define-read-only (get-product (product-id uint))
  (ok (map-get? products { product-id: product-id }))
)

;; Get warranty claim information
(define-read-only (get-claim (claim-id uint))
  (ok (map-get? warranty-claims { claim-id: claim-id }))
)

;; Check if an address is an authorized validator
(define-read-only (is-validator (validator principal))
  (match (map-get? validators { validator: validator })
    validator-info (ok (get is-authorized validator-info))
    (ok false)
  )
)

;; Get customer contribution information
(define-read-only (get-contribution (contributor principal))
  (ok (map-get? customer-contributions { contributor: contributor }))
)

;; Get the contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get current claim counter
(define-read-only (get-claim-counter)
  (ok (var-get claim-counter))
)

;; private functions
;;
