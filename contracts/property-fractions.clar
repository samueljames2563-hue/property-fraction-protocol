;; Property Fraction Protocol
;; Enables fractional ownership of real estate with rental dividend distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-not-authorized (err u105))
(define-constant err-property-inactive (err u106))
(define-constant err-invalid-fractions (err u107))
(define-constant err-no-dividends (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-invalid-price (err u110))
(define-constant err-calculation-error (err u111))
(define-constant err-zero-address (err u112))
(define-constant err-self-transfer (err u113))

;; Data Variables
(define-data-var property-counter uint u0)
(define-data-var platform-fee-percent uint u2)
(define-data-var platform-fee-balance uint u0)

;; Data Maps
(define-map properties
  { property-id: uint }
  {
    manager: principal,
    property-address: (string-ascii 256),
    property-name: (string-ascii 128),
    total-fractions: uint,
    fractions-sold: uint,
    price-per-fraction: uint,
    total-rental-deposited: uint,
    is-active: bool,
    registration-height: uint
  }
)

(define-map fraction-ownership
  { property-id: uint, owner: principal }
  { fractions-owned: uint }
)

(define-map property-dividend-pool
  { property-id: uint }
  { total-dividends: uint, dividend-per-fraction: uint }
)

(define-map owner-dividend-claimed
  { property-id: uint, owner: principal }
  { claimed-amount: uint, last-claim-height: uint }
)

(define-map authorized-managers
  { manager: principal }
  { authorized: bool }
)

(define-map property-metadata
  { property-id: uint }
  {
    property-type: (string-ascii 64),
    square-footage: uint,
    year-built: uint,
    bedrooms: uint,
    bathrooms: uint
  }
)

(define-map owner-properties
  { owner: principal, index: uint }
  { property-id: uint }
)

(define-map owner-property-count
  { owner: principal }
  { count: uint }
)

;; Private Functions
(define-private (calculate-cost (fractions uint) (price-per-fraction uint))
  (if (or (is-eq fractions u0) (is-eq price-per-fraction u0))
    u0
    (* fractions price-per-fraction)
  )
)

(define-private (calculate-platform-fee (amount uint))
  (let ((fee-percent (var-get platform-fee-percent)))
    (/ (* amount fee-percent) u100)
  )
)

(define-private (safe-add (a uint) (b uint))
  (let ((result (+ a b)))
    (if (>= result a)
      (ok result)
      (err err-calculation-error)
    )
  )
)

(define-private (safe-subtract (a uint) (b uint))
  (if (>= a b)
    (ok (- a b))
    (err err-calculation-error)
  )
)

;; Read-Only Functions
(define-read-only (get-property-details (property-id uint))
  (map-get? properties { property-id: property-id })
)

(define-read-only (get-property-metadata (property-id uint))
  (map-get? property-metadata { property-id: property-id })
)

(define-read-only (get-fraction-balance (property-id uint) (owner principal))
  (default-to 
    { fractions-owned: u0 }
    (map-get? fraction-ownership { property-id: property-id, owner: owner })
  )
)

(define-read-only (get-dividend-info (property-id uint))
  (map-get? property-dividend-pool { property-id: property-id })
)

(define-read-only (get-claimed-dividends (property-id uint) (owner principal))
  (map-get? owner-dividend-claimed { property-id: property-id, owner: owner })
)

(define-read-only (calculate-pending-dividends (property-id uint) (owner principal))
  (let (
    (ownership (get-fraction-balance property-id owner))
    (fractions (get fractions-owned ownership))
    (dividend-pool (get-dividend-info property-id))
    (claimed-data (get-claimed-dividends property-id owner))
  )
    (match dividend-pool
      pool-data
        (let (
          (dividend-per-fraction (get dividend-per-fraction pool-data))
          (total-entitled (* fractions dividend-per-fraction))
          (already-claimed (match claimed-data
                            claim-data (get claimed-amount claim-data)
                            u0))
        )
          (if (> total-entitled already-claimed)
            (ok (- total-entitled already-claimed))
            (ok u0)
          )
        )
      (ok u0)
    )
  )
)

(define-read-only (get-property-count)
  (var-get property-counter)
)

(define-read-only (get-platform-fee-balance)
  (var-get platform-fee-balance)
)

(define-read-only (is-manager-authorized (manager principal))
  (default-to 
    false
    (get authorized (map-get? authorized-managers { manager: manager }))
  )
)

(define-read-only (get-owner-property-count (owner principal))
  (default-to 
    u0
    (get count (map-get? owner-property-count { owner: owner }))
  )
)

(define-read-only (get-owner-property-at-index (owner principal) (index uint))
  (map-get? owner-properties { owner: owner, index: index })
)

;; Public Functions
(define-public (authorize-manager (manager principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-managers { manager: manager } { authorized: true }))
  )
)

(define-public (revoke-manager (manager principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-managers { manager: manager } { authorized: false }))
  )
)

(define-public (register-property 
    (property-address (string-ascii 256))
    (property-name (string-ascii 128))
    (total-fractions uint)
    (price-per-fraction uint)
    (property-type (string-ascii 64))
    (square-footage uint)
    (year-built uint)
    (bedrooms uint)
    (bathrooms uint)
  )
  (let (
    (new-property-id (+ (var-get property-counter) u1))
    (manager tx-sender)
  )
    (asserts! (or (is-eq manager contract-owner) (is-manager-authorized manager)) err-not-authorized)
    (asserts! (> total-fractions u0) err-invalid-fractions)
    (asserts! (> price-per-fraction u0) err-invalid-price)
    
    (map-set properties
      { property-id: new-property-id }
      {
        manager: manager,
        property-address: property-address,
        property-name: property-name,
        total-fractions: total-fractions,
        fractions-sold: u0,
        price-per-fraction: price-per-fraction,
        total-rental-deposited: u0,
        is-active: true,
        registration-height: stacks-block-height
      }
    )
    
    (map-set property-metadata
      { property-id: new-property-id }
      {
        property-type: property-type,
        square-footage: square-footage,
        year-built: year-built,
        bedrooms: bedrooms,
        bathrooms: bathrooms
      }
    )
    
    (map-set property-dividend-pool
      { property-id: new-property-id }
      { total-dividends: u0, dividend-per-fraction: u0 }
    )
    
    (var-set property-counter new-property-id)
    (ok new-property-id)
  )
)

(define-public (purchase-fractions (property-id uint) (fraction-amount uint))
  (let (
    (property-data (unwrap! (get-property-details property-id) err-not-found))
    (buyer tx-sender)
    (price-per-fraction (get price-per-fraction property-data))
    (total-cost (calculate-cost fraction-amount price-per-fraction))
    (manager (get manager property-data))
    (current-sold (get fractions-sold property-data))
    (total-fractions (get total-fractions property-data))
    (current-ownership (get-fraction-balance property-id buyer))
    (current-fractions (get fractions-owned current-ownership))
  )
    (asserts! (get is-active property-data) err-property-inactive)
    (asserts! (> fraction-amount u0) err-invalid-amount)
    (asserts! (<= (+ current-sold fraction-amount) total-fractions) err-insufficient-balance)
    (asserts! (> total-cost u0) err-invalid-amount)
    
    (try! (stx-transfer? total-cost buyer manager))
    
    (map-set fraction-ownership
      { property-id: property-id, owner: buyer }
      { fractions-owned: (+ current-fractions fraction-amount) }
    )
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { fractions-sold: (+ current-sold fraction-amount) })
    )
    
    (let ((owner-count (get-owner-property-count buyer)))
      (if (is-eq current-fractions u0)
        (begin
          (map-set owner-properties
            { owner: buyer, index: owner-count }
            { property-id: property-id }
          )
          (map-set owner-property-count
            { owner: buyer }
            { count: (+ owner-count u1) }
          )
        )
        true
      )
    )
    
    (ok true)
  )
)

(define-public (deposit-rental-income (property-id uint) (amount uint))
  (let (
    (property-data (unwrap! (get-property-details property-id) err-not-found))
    (manager (get manager property-data))
    (fractions-sold (get fractions-sold property-data))
    (platform-fee (calculate-platform-fee amount))
    (net-amount (- amount platform-fee))
    (dividend-pool (unwrap! (get-dividend-info property-id) err-not-found))
    (current-total-dividends (get total-dividends dividend-pool))
  )
    (asserts! (is-eq tx-sender manager) err-not-authorized)
    (asserts! (get is-active property-data) err-property-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> fractions-sold u0) err-invalid-fractions)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (var-set platform-fee-balance (+ (var-get platform-fee-balance) platform-fee))
    
    (let ((new-dividend-per-fraction (/ net-amount fractions-sold)))
      (map-set property-dividend-pool
        { property-id: property-id }
        {
          total-dividends: (+ current-total-dividends net-amount),
          dividend-per-fraction: (+ (get dividend-per-fraction dividend-pool) new-dividend-per-fraction)
        }
      )
    )
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { total-rental-deposited: (+ (get total-rental-deposited property-data) amount) })
    )
    
    (ok true)
  )
)

(define-public (claim-dividends (property-id uint))
  (let (
    (claimer tx-sender)
    (pending (unwrap! (calculate-pending-dividends property-id claimer) err-calculation-error))
    (claimed-data (get-claimed-dividends property-id claimer))
    (previous-claimed (match claimed-data
                        data (get claimed-amount data)
                        u0))
  )
    (asserts! (> pending u0) err-no-dividends)
    
    (try! (as-contract (stx-transfer? pending tx-sender claimer)))
    
    (map-set owner-dividend-claimed
      { property-id: property-id, owner: claimer }
      {
        claimed-amount: (+ previous-claimed pending),
        last-claim-height: stacks-block-height
      }
    )
    
    (ok pending)
  )
)

(define-public (transfer-fractions (property-id uint) (amount uint) (recipient principal))
  (let (
    (sender tx-sender)
    (sender-balance (get-fraction-balance property-id sender))
    (sender-fractions (get fractions-owned sender-balance))
    (recipient-balance (get-fraction-balance property-id recipient))
    (recipient-fractions (get fractions-owned recipient-balance))
    (property-data (unwrap! (get-property-details property-id) err-not-found))
  )
    (asserts! (not (is-eq sender recipient)) err-self-transfer)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= sender-fractions amount) err-insufficient-balance)
    (asserts! (get is-active property-data) err-property-inactive)
    
    (map-set fraction-ownership
      { property-id: property-id, owner: sender }
      { fractions-owned: (- sender-fractions amount) }
    )
    
    (map-set fraction-ownership
      { property-id: property-id, owner: recipient }
      { fractions-owned: (+ recipient-fractions amount) }
    )
    
    (if (is-eq recipient-fractions u0)
      (let ((recipient-count (get-owner-property-count recipient)))
        (begin
          (map-set owner-properties
            { owner: recipient, index: recipient-count }
            { property-id: property-id }
          )
          (map-set owner-property-count
            { owner: recipient }
            { count: (+ recipient-count u1) }
          )
        )
      )
      true
    )
    
    (ok true)
  )
)

(define-public (update-property-price (property-id uint) (new-price uint))
  (let (
    (property-data (unwrap! (get-property-details property-id) err-not-found))
    (manager (get manager property-data))
  )
    (asserts! (is-eq tx-sender manager) err-not-authorized)
    (asserts! (> new-price u0) err-invalid-price)
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { price-per-fraction: new-price })
    )
    
    (ok true)
  )
)

(define-public (deactivate-property (property-id uint))
  (let (
    (property-data (unwrap! (get-property-details property-id) err-not-found))
    (manager (get manager property-data))
  )
    (asserts! (is-eq tx-sender manager) err-not-authorized)
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-property (property-id uint))
  (let (
    (property-data (unwrap! (get-property-details property-id) err-not-found))
    (manager (get manager property-data))
  )
    (asserts! (is-eq tx-sender manager) err-not-authorized)
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { is-active: true })
    )
    
    (ok true)
  )
)

(define-public (withdraw-platform-fees)
  (let ((balance (var-get platform-fee-balance)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> balance u0) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? balance tx-sender contract-owner)))
    (var-set platform-fee-balance u0)
    
    (ok balance)
  )
)

(define-public (update-platform-fee (new-fee-percent uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percent u10) err-invalid-amount)
    (var-set platform-fee-percent new-fee-percent)
    (ok true)
  )
)

;; title: property-fractions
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

