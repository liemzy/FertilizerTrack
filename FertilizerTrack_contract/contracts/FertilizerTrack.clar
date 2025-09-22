
;; title: FertilizerTrack
;; version: 1.0.0
;; summary: Supply chain tracking smart contract for fertilizer composition and application verification
;; description: This contract enables tracking of fertilizer batches from production to application,
;;              including composition verification, quality control, and supply chain transparency.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-BATCH-NOT-FOUND (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-COMPOSITION (err u103))
(define-constant ERR-BATCH-ALREADY-SHIPPED (err u104))
(define-constant ERR-BATCH-NOT-SHIPPED (err u105))
(define-constant ERR-INVALID-APPLICATION (err u106))

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Batch counter for unique IDs
(define-data-var batch-counter uint u0)

;; Data structure for fertilizer batch
(define-map fertilizer-batches
  { batch-id: uint }
  {
    manufacturer: principal,
    batch-number: (string-ascii 32),
    production-date: uint,
    nitrogen-percent: uint,    ;; N percentage * 100 (e.g., 1500 = 15.00%)
    phosphorus-percent: uint,  ;; P percentage * 100
    potassium-percent: uint,   ;; K percentage * 100
    weight-kg: uint,
    quality-certified: bool,
    shipped: bool,
    shipped-to: (optional principal),
    shipped-date: (optional uint)
  }
)

;; Data structure for fertilizer applications
(define-map fertilizer-applications
  { application-id: uint }
  {
    batch-id: uint,
    applicator: principal,
    farm-location: (string-ascii 64),
    application-date: uint,
    amount-applied-kg: uint,
    crop-type: (string-ascii 32),
    verified: bool,
    verifier: (optional principal)
  }
)

;; Application counter
(define-data-var application-counter uint u0)

;; Authorized manufacturers
(define-map authorized-manufacturers principal bool)

;; Authorized verifiers (for application verification)
(define-map authorized-verifiers principal bool)

;; Public function to register a new fertilizer batch
(define-public (register-batch
  (batch-number (string-ascii 32))
  (nitrogen-percent uint)
  (phosphorus-percent uint)
  (potassium-percent uint)
  (weight-kg uint))
  (let (
    (batch-id (+ (var-get batch-counter) u1))
    (caller tx-sender)
  )
    ;; Check if caller is authorized manufacturer
    (asserts! (default-to false (map-get? authorized-manufacturers caller)) ERR-NOT-AUTHORIZED)

    ;; Validate composition percentages (total should not exceed 10000 = 100%)
    (asserts! (<= (+ nitrogen-percent phosphorus-percent potassium-percent) u10000) ERR-INVALID-COMPOSITION)

    ;; Create new batch
    (map-set fertilizer-batches
      { batch-id: batch-id }
      {
        manufacturer: caller,
        batch-number: batch-number,
        production-date: block-height,
        nitrogen-percent: nitrogen-percent,
        phosphorus-percent: phosphorus-percent,
        potassium-percent: potassium-percent,
        weight-kg: weight-kg,
        quality-certified: false,
        shipped: false,
        shipped-to: none,
        shipped-date: none
      }
    )

    ;; Update batch counter
    (var-set batch-counter batch-id)

    (ok batch-id)
  )
)

;; Public function to certify batch quality
(define-public (certify-batch-quality (batch-id uint))
  (let (
    (batch (unwrap! (map-get? fertilizer-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
    (caller tx-sender)
  )
    ;; Only manufacturer can certify their own batch
    (asserts! (is-eq caller (get manufacturer batch)) ERR-NOT-AUTHORIZED)

    ;; Update batch with quality certification
    (map-set fertilizer-batches
      { batch-id: batch-id }
      (merge batch { quality-certified: true })
    )

    (ok true)
  )
)

;; Public function to ship a batch
(define-public (ship-batch (batch-id uint) (recipient principal))
  (let (
    (batch (unwrap! (map-get? fertilizer-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
    (caller tx-sender)
  )
    ;; Only manufacturer can ship their own batch
    (asserts! (is-eq caller (get manufacturer batch)) ERR-NOT-AUTHORIZED)

    ;; Batch must be quality certified
    (asserts! (get quality-certified batch) ERR-NOT-AUTHORIZED)

    ;; Batch must not already be shipped
    (asserts! (not (get shipped batch)) ERR-BATCH-ALREADY-SHIPPED)

    ;; Update batch with shipping information
    (map-set fertilizer-batches
      { batch-id: batch-id }
      (merge batch {
        shipped: true,
        shipped-to: (some recipient),
        shipped-date: (some block-height)
      })
    )

    (ok true)
  )
)

;; Public function to record fertilizer application
(define-public (record-application
  (batch-id uint)
  (farm-location (string-ascii 64))
  (amount-applied-kg uint)
  (crop-type (string-ascii 32)))
  (let (
    (batch (unwrap! (map-get? fertilizer-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
    (application-id (+ (var-get application-counter) u1))
    (caller tx-sender)
  )
    ;; Batch must be shipped
    (asserts! (get shipped batch) ERR-BATCH-NOT-SHIPPED)

    ;; Only the recipient can record application
    (asserts! (is-eq (some caller) (get shipped-to batch)) ERR-NOT-AUTHORIZED)

    ;; Amount applied should not exceed batch weight
    (asserts! (<= amount-applied-kg (get weight-kg batch)) ERR-INVALID-APPLICATION)

    ;; Create application record
    (map-set fertilizer-applications
      { application-id: application-id }
      {
        batch-id: batch-id,
        applicator: caller,
        farm-location: farm-location,
        application-date: block-height,
        amount-applied-kg: amount-applied-kg,
        crop-type: crop-type,
        verified: false,
        verifier: none
      }
    )

    ;; Update application counter
    (var-set application-counter application-id)

    (ok application-id)
  )
)

;; Public function to verify an application
(define-public (verify-application (application-id uint))
  (let (
    (application (unwrap! (map-get? fertilizer-applications { application-id: application-id }) ERR-BATCH-NOT-FOUND))
    (caller tx-sender)
  )
    ;; Only authorized verifiers can verify applications
    (asserts! (default-to false (map-get? authorized-verifiers caller)) ERR-NOT-AUTHORIZED)

    ;; Update application with verification
    (map-set fertilizer-applications
      { application-id: application-id }
      (merge application {
        verified: true,
        verifier: (some caller)
      })
    )

    (ok true)
  )
)

;; Admin function to authorize manufacturer
(define-public (authorize-manufacturer (manufacturer principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-manufacturers manufacturer true)
    (ok true)
  )
)

;; Admin function to authorize verifier
(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-verifiers verifier true)
    (ok true)
  )
)

;; Read-only function to get batch information
(define-read-only (get-batch-info (batch-id uint))
  (map-get? fertilizer-batches { batch-id: batch-id })
)

;; Read-only function to get application information
(define-read-only (get-application-info (application-id uint))
  (map-get? fertilizer-applications { application-id: application-id })
)

;; Read-only function to check if address is authorized manufacturer
(define-read-only (is-authorized-manufacturer (address principal))
  (default-to false (map-get? authorized-manufacturers address))
)

;; Read-only function to check if address is authorized verifier
(define-read-only (is-authorized-verifier (address principal))
  (default-to false (map-get? authorized-verifiers address))
)

;; Read-only function to get current batch counter
(define-read-only (get-batch-counter)
  (var-get batch-counter)
)

;; Read-only function to get current application counter
(define-read-only (get-application-counter)
  (var-get application-counter)
)

;; Read-only function to get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)
