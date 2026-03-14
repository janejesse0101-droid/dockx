;; DockX - Blockchain Cross-Dock System
;; Optimizes hub-to-hub transfer operations with transparent tracking and verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-capacity-exceeded (err u105))
(define-constant err-invalid-transfer (err u106))
(define-constant err-shipment-in-transit (err u107))
(define-constant err-invalid-hub (err u108))
(define-constant err-invalid-shipment (err u109))

;; Shipment Status Constants
(define-constant status-created u1)
(define-constant status-at-origin u2)
(define-constant status-in-transit u3)
(define-constant status-at-destination u4)
(define-constant status-delivered u5)
(define-constant status-cancelled u6)

;; Data Variables
(define-data-var hub-nonce uint u0)
(define-data-var shipment-nonce uint u0)
(define-data-var total-hubs uint u0)
(define-data-var total-shipments uint u0)
(define-data-var total-transfers uint u0)

;; Data Maps

;; Hub storage with location and capacity management
(define-map hubs
  { hub-id: uint }
  {
    name: (string-ascii 50),
    location: (string-ascii 100),
    max-capacity: uint,
    current-load: uint,
    operator: principal,
    active: bool,
    created-at: uint
  }
)

;; Shipment tracking with comprehensive metadata
(define-map shipments
  { shipment-id: uint }
  {
    origin-hub: uint,
    destination-hub: uint,
    current-hub: uint,
    cargo-description: (string-ascii 200),
    weight: uint,
    status: uint,
    creator: principal,
    created-at: uint,
    last-updated: uint,
    estimated-delivery: uint
  }
)

;; Transfer history for audit trail
(define-map transfer-records
  { transfer-id: uint }
  {
    shipment-id: uint,
    from-hub: uint,
    to-hub: uint,
    transferred-by: principal,
    timestamp: uint,
    notes: (string-ascii 200)
  }
)

;; Operator authorization
(define-map authorized-operators
  { operator: principal }
  { authorized: bool, authorized-at: uint }
)

;; Hub to shipments mapping for capacity tracking
(define-map hub-shipments
  { hub-id: uint, shipment-id: uint }
  { active: bool }
)

;; Shipment transfer count
(define-map shipment-transfers
  { shipment-id: uint }
  { count: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller is authorized operator
(define-private (is-authorized-operator (operator principal))
  (default-to false
    (get authorized (map-get? authorized-operators { operator: operator }))
  )
)

;; Validate hub exists and is active
(define-private (validate-hub (hub-id uint))
  (match (map-get? hubs { hub-id: hub-id })
    hub (if (get active hub)
      (ok true)
      (err err-invalid-hub)
    )
    (err err-not-found)
  )
)

;; Validate shipment exists
(define-private (validate-shipment (shipment-id uint))
  (match (map-get? shipments { shipment-id: shipment-id })
    shipment (ok true)
    (err err-not-found)
  )
)

;; Check hub capacity
(define-private (check-hub-capacity (hub-id uint))
  (match (map-get? hubs { hub-id: hub-id })
    hub (if (< (get current-load hub) (get max-capacity hub))
      (ok true)
      (err err-capacity-exceeded)
    )
    (err err-not-found)
  )
)

;; Increment hub load
(define-private (increment-hub-load (hub-id uint))
  (match (map-get? hubs { hub-id: hub-id })
    hub (begin
      (map-set hubs
        { hub-id: hub-id }
        (merge hub { current-load: (+ (get current-load hub) u1) })
      )
      (ok true)
    )
    (err err-not-found)
  )
)

;; Decrement hub load
(define-private (decrement-hub-load (hub-id uint))
  (match (map-get? hubs { hub-id: hub-id })
    hub (begin
      (map-set hubs
        { hub-id: hub-id }
        (merge hub { 
          current-load: (if (> (get current-load hub) u0)
            (- (get current-load hub) u1)
            u0
          )
        })
      )
      (ok true)
    )
    (err err-not-found)
  )
)

;; Update shipment timestamp
(define-private (update-shipment-timestamp (shipment-id uint))
  (match (map-get? shipments { shipment-id: shipment-id })
    shipment (begin
      (map-set shipments
        { shipment-id: shipment-id }
        (merge shipment { last-updated: stacks-block-height })
      )
      (ok true)
    )
    (err err-not-found)
  )
)

;; Public Functions

;; Register a new cross-dock hub
(define-public (register-hub (name (string-ascii 50)) (location (string-ascii 100)) (max-capacity uint))
  (let
    (
      (new-hub-id (+ (var-get hub-nonce) u1))
    )
    (asserts! (is-authorized-operator tx-sender) err-unauthorized)
    (asserts! (> max-capacity u0) err-invalid-hub)
    
    (map-set hubs
      { hub-id: new-hub-id }
      {
        name: name,
        location: location,
        max-capacity: max-capacity,
        current-load: u0,
        operator: tx-sender,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    (var-set hub-nonce new-hub-id)
    (var-set total-hubs (+ (var-get total-hubs) u1))
    (ok new-hub-id)
  )
)

;; Create a new shipment
(define-public (create-shipment 
  (origin-hub uint) 
  (destination-hub uint) 
  (cargo-description (string-ascii 200)) 
  (weight uint)
  (estimated-delivery uint)
)
  (let
    (
      (new-shipment-id (+ (var-get shipment-nonce) u1))
      (origin-hub-data (unwrap! (map-get? hubs { hub-id: origin-hub }) err-not-found))
      (dest-hub-data (unwrap! (map-get? hubs { hub-id: destination-hub }) err-not-found))
    )
    (asserts! (is-authorized-operator tx-sender) err-unauthorized)
    (asserts! (not (is-eq origin-hub destination-hub)) err-invalid-shipment)
    (asserts! (get active origin-hub-data) err-invalid-hub)
    (asserts! (get active dest-hub-data) err-invalid-hub)
    (asserts! (> weight u0) err-invalid-shipment)
    
    ;; Check origin hub capacity
    (asserts! (< (get current-load origin-hub-data) (get max-capacity origin-hub-data)) err-capacity-exceeded)
    
    (map-set shipments
      { shipment-id: new-shipment-id }
      {
        origin-hub: origin-hub,
        destination-hub: destination-hub,
        current-hub: origin-hub,
        cargo-description: cargo-description,
        weight: weight,
        status: status-created,
        creator: tx-sender,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        estimated-delivery: estimated-delivery
      }
    )
    
    ;; Add shipment to hub tracking
    (map-set hub-shipments
      { hub-id: origin-hub, shipment-id: new-shipment-id }
      { active: true }
    )
    
    ;; Initialize transfer count
    (map-set shipment-transfers
      { shipment-id: new-shipment-id }
      { count: u0 }
    )
    
    ;; Increment hub load
    (map-set hubs
      { hub-id: origin-hub }
      (merge origin-hub-data { current-load: (+ (get current-load origin-hub-data) u1) })
    )
    
    (var-set shipment-nonce new-shipment-id)
    (var-set total-shipments (+ (var-get total-shipments) u1))
    (ok new-shipment-id)
  )
)

;; Update shipment status
(define-public (update-shipment-status (shipment-id uint) (new-status uint))
  (let
    (
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) err-not-found))
    )
    (asserts! (is-authorized-operator tx-sender) err-unauthorized)
    (asserts! (and (>= new-status status-created) (<= new-status status-cancelled)) err-invalid-status)
    
    (map-set shipments
      { shipment-id: shipment-id }
      (merge shipment { 
        status: new-status,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Transfer shipment between hubs
(define-public (transfer-shipment (shipment-id uint) (to-hub uint) (notes (string-ascii 200)))
  (let
    (
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) err-not-found))
      (from-hub (get current-hub shipment))
      (new-transfer-id (+ (var-get total-transfers) u1))
      (transfer-count (default-to { count: u0 } (map-get? shipment-transfers { shipment-id: shipment-id })))
    )
    (asserts! (is-authorized-operator tx-sender) err-unauthorized)
    (asserts! (not (is-eq from-hub to-hub)) err-invalid-transfer)
    
    ;; Validate destination hub exists and is active
    (let
      (
        (to-hub-data (unwrap! (map-get? hubs { hub-id: to-hub }) err-not-found))
      )
      (asserts! (get active to-hub-data) err-invalid-hub)
      (asserts! (< (get current-load to-hub-data) (get max-capacity to-hub-data)) err-capacity-exceeded)
      true
    )
    
    ;; Update hub loads
    (match (map-get? hubs { hub-id: from-hub })
      from-hub-data
        (map-set hubs
          { hub-id: from-hub }
          (merge from-hub-data { 
            current-load: (if (> (get current-load from-hub-data) u0)
              (- (get current-load from-hub-data) u1)
              u0
            )
          })
        )
      false
    )
    
    (match (map-get? hubs { hub-id: to-hub })
      dest-hub-data
        (map-set hubs
          { hub-id: to-hub }
          (merge dest-hub-data { current-load: (+ (get current-load dest-hub-data) u1) })
        )
      false
    )
    
    ;; Update shipment location and status
    (map-set shipments
      { shipment-id: shipment-id }
      (merge shipment { 
        current-hub: to-hub,
        status: (if (is-eq to-hub (get destination-hub shipment))
          status-at-destination
          status-in-transit
        ),
        last-updated: stacks-block-height
      })
    )
    
    ;; Record transfer
    (map-set transfer-records
      { transfer-id: new-transfer-id }
      {
        shipment-id: shipment-id,
        from-hub: from-hub,
        to-hub: to-hub,
        transferred-by: tx-sender,
        timestamp: stacks-block-height,
        notes: notes
      }
    )
    
    ;; Update hub-shipments mapping
    (map-set hub-shipments
      { hub-id: from-hub, shipment-id: shipment-id }
      { active: false }
    )
    
    (map-set hub-shipments
      { hub-id: to-hub, shipment-id: shipment-id }
      { active: true }
    )
    
    ;; Increment transfer count
    (map-set shipment-transfers
      { shipment-id: shipment-id }
      { count: (+ (get count transfer-count) u1) }
    )
    
    (var-set total-transfers new-transfer-id)
    (ok new-transfer-id)
  )
)

;; Authorize an operator
(define-public (authorize-operator (operator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set authorized-operators
      { operator: operator }
      { authorized: true, authorized-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Revoke operator authorization
(define-public (revoke-operator (operator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set authorized-operators
      { operator: operator }
      { authorized: false, authorized-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Deactivate a hub
(define-public (deactivate-hub (hub-id uint))
  (let
    (
      (hub (unwrap! (map-get? hubs { hub-id: hub-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-eq (get current-load hub) u0) err-capacity-exceeded)
    
    (map-set hubs
      { hub-id: hub-id }
      (merge hub { active: false })
    )
    (ok true)
  )
)

;; Reactivate a hub
(define-public (reactivate-hub (hub-id uint))
  (let
    (
      (hub (unwrap! (map-get? hubs { hub-id: hub-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (map-set hubs
      { hub-id: hub-id }
      (merge hub { active: true })
    )
    (ok true)
  )
)

;; Update hub capacity
(define-public (update-hub-capacity (hub-id uint) (new-capacity uint))
  (let
    (
      (hub (unwrap! (map-get? hubs { hub-id: hub-id }) err-not-found))
    )
    (asserts! (is-authorized-operator tx-sender) err-unauthorized)
    (asserts! (>= new-capacity (get current-load hub)) err-capacity-exceeded)
    
    (map-set hubs
      { hub-id: hub-id }
      (merge hub { max-capacity: new-capacity })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get hub information
(define-read-only (get-hub (hub-id uint))
  (ok (map-get? hubs { hub-id: hub-id }))
)

;; Get shipment information
(define-read-only (get-shipment (shipment-id uint))
  (ok (map-get? shipments { shipment-id: shipment-id }))
)

;; Get transfer record
(define-read-only (get-transfer-record (transfer-id uint))
  (ok (map-get? transfer-records { transfer-id: transfer-id }))
)

;; Get hub current load
(define-read-only (get-hub-current-load (hub-id uint))
  (ok (get current-load (unwrap! (map-get? hubs { hub-id: hub-id }) err-not-found)))
)

;; Check if operator is authorized
(define-read-only (is-operator (operator principal))
  (ok (is-authorized-operator operator))
)

;; Get total shipments created
(define-read-only (get-shipment-count)
  (ok (var-get total-shipments))
)

;; Get total hubs registered
(define-read-only (get-hub-count)
  (ok (var-get total-hubs))
)

;; Get total transfers
(define-read-only (get-transfer-count)
  (ok (var-get total-transfers))
)

;; Get shipment transfer count
(define-read-only (get-shipment-transfer-count (shipment-id uint))
  (ok (get count (default-to { count: u0 } (map-get? shipment-transfers { shipment-id: shipment-id }))))
)

;; Check if shipment is at hub
(define-read-only (is-shipment-at-hub (hub-id uint) (shipment-id uint))
  (ok (default-to false (get active (map-get? hub-shipments { hub-id: hub-id, shipment-id: shipment-id }))))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

