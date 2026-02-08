;; HerdX Livestock Marketplace Smart Contract
;; A decentralized platform for verified cattle trading with ownership tracking,
;; health certification, and secure marketplace transactions.

;; =============================================================================
;; CONSTANTS
;; =============================================================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LIVESTOCK-NOT-FOUND (err u101))
(define-constant ERR-LIVESTOCK-ALREADY-EXISTS (err u102))
(define-constant ERR-NOT-OWNER (err u103))
(define-constant ERR-INVALID-PRICE (err u104))
(define-constant ERR-LISTING-NOT-FOUND (err u105))
(define-constant ERR-LIVESTOCK-NOT-FOR-SALE (err u106))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u107))
(define-constant ERR-CANNOT-BUY-OWN-LIVESTOCK (err u108))
(define-constant ERR-INVALID-HEALTH-STATUS (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Marketplace fee (2% = 200 basis points)
(define-constant MARKETPLACE-FEE u200)
(define-constant FEE-DENOMINATOR u10000)

;; Health status constants
(define-constant HEALTH-EXCELLENT "Excellent")
(define-constant HEALTH-GOOD "Good")
(define-constant HEALTH-FAIR "Fair")
(define-constant HEALTH-POOR "Poor")

;; =============================================================================
;; DATA STRUCTURES
;; =============================================================================

;; Livestock information structure
(define-map livestock-registry
  { livestock-id: uint }
  {
    owner: principal,
    breed: (string-ascii 50),
    age-months: uint,
    weight-kg: uint,
    health-status: (string-ascii 20),
    description: (string-ascii 200),
    registered-at: uint,
    verified: bool,
    location: (string-ascii 100)
  }
)

;; Ownership history tracking
(define-map ownership-history
  { livestock-id: uint, sequence: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transfer-date: uint,
    transfer-price: uint
  }
)

;; Health certificates
(define-map health-certificates
  { livestock-id: uint, cert-id: uint }
  {
    veterinarian: principal,
    issue-date: uint,
    expiry-date: uint,
    health-status: (string-ascii 20),
    notes: (string-ascii 300),
    verified: bool
  }
)

;; Market listings
(define-map market-listings
  { livestock-id: uint }
  {
    seller: principal,
    price: uint,
    listed-at: uint,
    description: (string-ascii 300),
    active: bool
  }
)

;; Transaction history
(define-map transaction-history
  { tx-id: uint }
  {
    livestock-id: uint,
    buyer: principal,
    seller: principal,
    price: uint,
    fee: uint,
    timestamp: uint
  }
)

;; Verified veterinarians
(define-map verified-veterinarians
  { veterinarian: principal }
  { verified: bool, registration-date: uint }
)

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

;; Counter for unique livestock IDs
(define-data-var next-livestock-id uint u1)

;; Counter for ownership history sequence
(define-data-var next-ownership-sequence uint u1)

;; Counter for health certificate IDs
(define-data-var next-cert-id uint u1)

;; Counter for transaction IDs
(define-data-var next-tx-id uint u1)

;; Total livestock registered
(define-data-var total-livestock-count uint u0)

;; Total transactions completed
(define-data-var total-transactions uint u0)

;; Contract active status
(define-data-var contract-active bool true)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

;; Calculate marketplace fee
(define-private (calculate-fee (price uint))
  (/ (* price MARKETPLACE-FEE) FEE-DENOMINATOR)
)

;; Validate health status
(define-private (is-valid-health-status (status (string-ascii 20)))
  (or 
    (is-eq status HEALTH-EXCELLENT)
    (or
      (is-eq status HEALTH-GOOD)
      (or
        (is-eq status HEALTH-FAIR)
        (is-eq status HEALTH-POOR)
      )
    )
  )
)

;; Check if livestock exists
(define-private (livestock-exists (livestock-id uint))
  (is-some (map-get? livestock-registry { livestock-id: livestock-id }))
)

;; Get livestock owner
(define-private (get-livestock-owner (livestock-id uint))
  (match (map-get? livestock-registry { livestock-id: livestock-id })
    livestock-data (some (get owner livestock-data))
    none
  )
)

;; Validate livestock ownership
(define-private (is-owner (livestock-id uint) (caller principal))
  (match (get-livestock-owner livestock-id)
    owner (is-eq owner caller)
    false
  )
)

;; Add ownership history record
(define-private (add-ownership-record (livestock-id uint) (prev-owner principal) (new-owner principal) (price uint))
  (let ((sequence (var-get next-ownership-sequence)))
    (map-set ownership-history
      { livestock-id: livestock-id, sequence: sequence }
      {
        previous-owner: prev-owner,
        new-owner: new-owner,
        transfer-date: stacks-block-height,
        transfer-price: price
      }
    )
    (var-set next-ownership-sequence (+ sequence u1))
    (ok sequence)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS
;; =============================================================================

;; Register new livestock
(define-public (register-livestock 
                (breed (string-ascii 50))
                (age-months uint)
                (weight-kg uint)
                (health-status (string-ascii 20))
                (description (string-ascii 200))
                (location (string-ascii 100)))
  (let ((livestock-id (var-get next-livestock-id)))
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-health-status health-status) ERR-INVALID-HEALTH-STATUS)
    (asserts! (> weight-kg u0) ERR-INVALID-PRICE)
    (asserts! (> age-months u0) ERR-INVALID-PRICE)
    
    ;; Register the livestock
    (map-set livestock-registry
      { livestock-id: livestock-id }
      {
        owner: tx-sender,
        breed: breed,
        age-months: age-months,
        weight-kg: weight-kg,
        health-status: health-status,
        description: description,
        registered-at: stacks-block-height,
        verified: false,
        location: location
      }
    )
    
    ;; Add initial ownership record
    (unwrap! (add-ownership-record livestock-id tx-sender tx-sender u0) ERR-TRANSFER-FAILED)
    
    ;; Update counters
    (var-set next-livestock-id (+ livestock-id u1))
    (var-set total-livestock-count (+ (var-get total-livestock-count) u1))
    
    (ok livestock-id)
  )
)

;; Transfer livestock ownership
(define-public (transfer-ownership (livestock-id uint) (new-owner principal))
  (let (
    (livestock-info (unwrap! (map-get? livestock-registry { livestock-id: livestock-id }) ERR-LIVESTOCK-NOT-FOUND))
    (current-owner (get owner livestock-info))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-OWNER)
    (asserts! (not (is-eq current-owner new-owner)) ERR-CANNOT-BUY-OWN-LIVESTOCK)
    
    ;; Update livestock registry
    (map-set livestock-registry
      { livestock-id: livestock-id }
      (merge livestock-info { owner: new-owner })
    )
    
    ;; Remove any existing market listing
    (map-delete market-listings { livestock-id: livestock-id })
    
    ;; Add ownership history record
    (unwrap! (add-ownership-record livestock-id current-owner new-owner u0) ERR-TRANSFER-FAILED)
    
    (ok true)
  )
)

;; List livestock for sale
(define-public (list-for-sale (livestock-id uint) (price uint) (listing-description (string-ascii 300)))
  (let ((livestock-info (unwrap! (map-get? livestock-registry { livestock-id: livestock-id }) ERR-LIVESTOCK-NOT-FOUND)))
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-owner livestock-id tx-sender) ERR-NOT-OWNER)
    (asserts! (> price u0) ERR-INVALID-PRICE)
    
    ;; Create market listing
    (map-set market-listings
      { livestock-id: livestock-id }
      {
        seller: tx-sender,
        price: price,
        listed-at: stacks-block-height,
        description: listing-description,
        active: true
      }
    )
    
    (ok true)
  )
)

;; Purchase livestock
(define-public (purchase-livestock (livestock-id uint))
  (let (
    (listing (unwrap! (map-get? market-listings { livestock-id: livestock-id }) ERR-LISTING-NOT-FOUND))
    (livestock-info (unwrap! (map-get? livestock-registry { livestock-id: livestock-id }) ERR-LIVESTOCK-NOT-FOUND))
    (seller (get seller listing))
    (price (get price listing))
    (fee (calculate-fee price))
    (seller-amount (- price fee))
    (tx-id (var-get next-tx-id))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (get active listing) ERR-LIVESTOCK-NOT-FOR-SALE)
    (asserts! (not (is-eq tx-sender seller)) ERR-CANNOT-BUY-OWN-LIVESTOCK)
    
    ;; Transfer STX from buyer to seller
    (try! (stx-transfer? seller-amount tx-sender seller))
    
    ;; Transfer marketplace fee to contract owner
    (try! (stx-transfer? fee tx-sender CONTRACT-OWNER))
    
    ;; Update livestock ownership
    (map-set livestock-registry
      { livestock-id: livestock-id }
      (merge livestock-info { owner: tx-sender })
    )
    
    ;; Remove market listing
    (map-delete market-listings { livestock-id: livestock-id })
    
    ;; Add ownership history record
    (unwrap! (add-ownership-record livestock-id seller tx-sender price) ERR-TRANSFER-FAILED)
    
    ;; Record transaction
    (map-set transaction-history
      { tx-id: tx-id }
      {
        livestock-id: livestock-id,
        buyer: tx-sender,
        seller: seller,
        price: price,
        fee: fee,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update counters
    (var-set next-tx-id (+ tx-id u1))
    (var-set total-transactions (+ (var-get total-transactions) u1))
    
    (ok tx-id)
  )
)

;; Add health certificate
(define-public (add-health-certificate 
                (livestock-id uint)
                (health-status (string-ascii 20))
                (expiry-date uint)
                (notes (string-ascii 300)))
  (let ((cert-id (var-get next-cert-id)))
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (livestock-exists livestock-id) ERR-LIVESTOCK-NOT-FOUND)
    (asserts! (is-valid-health-status health-status) ERR-INVALID-HEALTH-STATUS)
    (asserts! (> expiry-date stacks-block-height) ERR-INVALID-PRICE)
    
    ;; Check if caller is verified veterinarian
    (asserts! (default-to false (get verified (map-get? verified-veterinarians { veterinarian: tx-sender }))) ERR-NOT-AUTHORIZED)
    
    ;; Add health certificate
    (map-set health-certificates
      { livestock-id: livestock-id, cert-id: cert-id }
      {
        veterinarian: tx-sender,
        issue-date: stacks-block-height,
        expiry-date: expiry-date,
        health-status: health-status,
        notes: notes,
        verified: true
      }
    )
    
    (var-set next-cert-id (+ cert-id u1))
    (ok cert-id)
  )
)

;; Verify livestock (admin function)
(define-public (verify-livestock (livestock-id uint))
  (let ((livestock-info (unwrap! (map-get? livestock-registry { livestock-id: livestock-id }) ERR-LIVESTOCK-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set livestock-registry
      { livestock-id: livestock-id }
      (merge livestock-info { verified: true })
    )
    
    (ok true)
  )
)

;; Add verified veterinarian (admin function)
(define-public (add-verified-veterinarian (veterinarian principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set verified-veterinarians
      { veterinarian: veterinarian }
      { verified: true, registration-date: stacks-block-height }
    )
    
    (ok true)
  )
)

;; Remove market listing
(define-public (remove-listing (livestock-id uint))
  (let ((listing (unwrap! (map-get? market-listings { livestock-id: livestock-id }) ERR-LISTING-NOT-FOUND)))
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq tx-sender (get seller listing)) ERR-NOT-OWNER)
    
    (map-delete market-listings { livestock-id: livestock-id })
    (ok true)
  )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

;; Get livestock information
(define-read-only (get-livestock-info (livestock-id uint))
  (map-get? livestock-registry { livestock-id: livestock-id })
)

;; Get livestock owner
(define-read-only (get-owner (livestock-id uint))
  (get-livestock-owner livestock-id)
)

;; Get market listing
(define-read-only (get-market-listing (livestock-id uint))
  (map-get? market-listings { livestock-id: livestock-id })
)

;; Get health certificate
(define-read-only (get-health-certificate (livestock-id uint) (cert-id uint))
  (map-get? health-certificates { livestock-id: livestock-id, cert-id: cert-id })
)

;; Get ownership history
(define-read-only (get-ownership-history (livestock-id uint) (sequence uint))
  (map-get? ownership-history { livestock-id: livestock-id, sequence: sequence })
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
  (map-get? transaction-history { tx-id: tx-id })
)

;; Check if veterinarian is verified
(define-read-only (is-verified-veterinarian (veterinarian principal))
  (default-to false (get verified (map-get? verified-veterinarians { veterinarian: veterinarian })))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-livestock: (var-get total-livestock-count),
    total-transactions: (var-get total-transactions),
    next-livestock-id: (var-get next-livestock-id),
    contract-active: (var-get contract-active)
  }
)

;; Get marketplace fee rate
(define-read-only (get-marketplace-fee)
  MARKETPLACE-FEE
)
