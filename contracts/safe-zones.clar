;; title: safe-zones
;; version: 1.0.0
;; summary: Safe zone registration and verification system for emergency evacuations
;; description: Manages verified safe zones with capacity tracking, ratings, and real-time availability

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_SAFE_ZONE_NOT_FOUND (err u101))
(define-constant ERR_SAFE_ZONE_EXISTS (err u102))
(define-constant ERR_INVALID_CAPACITY (err u103))
(define-constant ERR_INVALID_COORDINATES (err u104))
(define-constant ERR_INVALID_VERIFICATION_LEVEL (err u105))
(define-constant ERR_ALREADY_VERIFIED (err u106))
(define-constant ERR_INSUFFICIENT_VERIFICATION_LEVEL (err u107))
(define-constant ERR_INVALID_RATING (err u108))
(define-constant ERR_ZONE_FULL (err u109))
(define-constant ERR_ZONE_INACTIVE (err u110))

;; Safe zone categories
(define-constant CATEGORY_PUBLIC_BUILDING "public-building")
(define-constant CATEGORY_MEDICAL_FACILITY "medical-facility")
(define-constant CATEGORY_PRIVATE_RESIDENCE "private-residence")
(define-constant CATEGORY_COMMERCIAL_SPACE "commercial-space")
(define-constant CATEGORY_OUTDOOR_AREA "outdoor-area")

;; Verification levels
(define-constant VERIFICATION_SELF u1)
(define-constant VERIFICATION_COMMUNITY u2)
(define-constant VERIFICATION_AUTHORITY u3)
(define-constant VERIFICATION_GOVERNMENT u4)
(define-constant VERIFICATION_MILITARY u5)

;; Safe zone status
(define-constant STATUS_ACTIVE "active")
(define-constant STATUS_INACTIVE "inactive")
(define-constant STATUS_MAINTENANCE "maintenance")
(define-constant STATUS_FULL "full")
(define-constant STATUS_EMERGENCY_ONLY "emergency-only")

;; Geographic constants (scaled coordinates)
(define-constant MIN_LATITUDE u0)
(define-constant MAX_LATITUDE u18000) ;; 180.00 degrees scaled by 100
(define-constant MIN_LONGITUDE u0)
(define-constant MAX_LONGITUDE u36000) ;; 360.00 degrees scaled by 100

;; data vars
(define-data-var total-safe-zones uint u0)
(define-data-var next-zone-id uint u1)
(define-data-var contract-active bool true)

;; data maps
(define-map safe-zones
  { zone-id: uint }
  {
    owner: principal,
    name: (string-ascii 128),
    address: (string-ascii 256),
    category: (string-ascii 32),
    capacity: uint,
    current-occupancy: uint,
    latitude: uint,
    longitude: uint,
    verification-level: uint,
    verification-by: (optional principal),
    verification-block: (optional uint),
    status: (string-ascii 32),
    resources: (string-ascii 512),
    accessibility-features: (string-ascii 256),
    contact-info: (string-ascii 128),
    registration-block: uint,
    last-updated-block: uint,
    rating-sum: uint,
    rating-count: uint
  }
)

(define-map zone-by-owner
  { owner: principal, zone-id: uint }
  { active: bool }
)

(define-map verified-authorities
  { authority: principal }
  {
    authorized: bool,
    verification-level: uint,
    jurisdiction: (string-ascii 128)
  }
)

(define-map zone-ratings
  { zone-id: uint, rater: principal }
  {
    rating: uint,
    comment: (string-ascii 256),
    rating-block: uint
  }
)

(define-map geographic-zones
  { latitude-sector: uint, longitude-sector: uint }
  { zone-count: uint }
)

;; Occupancy tracking
(define-map zone-occupancy-log
  { zone-id: uint, log-id: uint }
  {
    occupancy: uint,
    timestamp-block: uint,
    reported-by: principal
  }
)

(define-map zone-occupancy-log-count
  { zone-id: uint }
  { count: uint }
)

;; public functions

;; Initialize contract with owner as first authority
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set verified-authorities
      { authority: CONTRACT_OWNER }
      {
        authorized: true,
        verification-level: VERIFICATION_MILITARY,
        jurisdiction: "Global Administrator"
      }
    )
    (ok true)
  )
)

;; Register a new safe zone
(define-public (register-safe-zone (name (string-ascii 128)) (address (string-ascii 256)) 
                                  (capacity uint) (latitude uint) (longitude uint)
                                  (category (string-ascii 32)) (resources (string-ascii 512))
                                  (accessibility-features (string-ascii 256)) (contact-info (string-ascii 128)))
  (let
    (
      (zone-id (var-get next-zone-id))
      (current-block stacks-block-height)
    )
    (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
    (asserts! (> capacity u0) ERR_INVALID_CAPACITY)
    (asserts! (and (>= latitude MIN_LATITUDE) (<= latitude MAX_LATITUDE)) ERR_INVALID_COORDINATES)
    (asserts! (and (>= longitude MIN_LONGITUDE) (<= longitude MAX_LONGITUDE)) ERR_INVALID_COORDINATES)
    (asserts! (> (len name) u0) ERR_INVALID_CAPACITY)
    (asserts! (is-valid-category category) ERR_INVALID_CAPACITY)
    
    ;; Create safe zone record
    (map-set safe-zones
      { zone-id: zone-id }
      {
        owner: tx-sender,
        name: name,
        address: address,
        category: category,
        capacity: capacity,
        current-occupancy: u0,
        latitude: latitude,
        longitude: longitude,
        verification-level: VERIFICATION_SELF,
        verification-by: none,
        verification-block: none,
        status: STATUS_ACTIVE,
        resources: resources,
        accessibility-features: accessibility-features,
        contact-info: contact-info,
        registration-block: current-block,
        last-updated-block: current-block,
        rating-sum: u0,
        rating-count: u0
      }
    )
    
    ;; Track owner's zones
    (map-set zone-by-owner
      { owner: tx-sender, zone-id: zone-id }
      { active: true }
    )
    
    ;; Update geographic zone count
    (let
      (
        (lat-sector (/ latitude u100))
        (long-sector (/ longitude u100))
        (current-count (default-to u0 (get zone-count (map-get? geographic-zones { latitude-sector: lat-sector, longitude-sector: long-sector }))))
      )
      (map-set geographic-zones
        { latitude-sector: lat-sector, longitude-sector: long-sector }
        { zone-count: (+ current-count u1) }
      )
    )
    
    ;; Initialize occupancy log count
    (map-set zone-occupancy-log-count
      { zone-id: zone-id }
      { count: u0 }
    )
    
    ;; Update counters
    (var-set total-safe-zones (+ (var-get total-safe-zones) u1))
    (var-set next-zone-id (+ zone-id u1))
    
    (ok zone-id)
  )
)

;; Verify a safe zone (authorities only)
(define-public (verify-safe-zone (zone-id uint) (verification-level uint))
  (let
    (
      (zone-data (unwrap! (map-get? safe-zones { zone-id: zone-id }) ERR_SAFE_ZONE_NOT_FOUND))
      (authority-data (unwrap! (map-get? verified-authorities { authority: tx-sender }) ERR_NOT_AUTHORIZED))
    )
    (asserts! (get authorized authority-data) ERR_NOT_AUTHORIZED)
    (asserts! (>= (get verification-level authority-data) verification-level) ERR_INSUFFICIENT_VERIFICATION_LEVEL)
    (asserts! (and (>= verification-level VERIFICATION_SELF) (<= verification-level VERIFICATION_MILITARY)) ERR_INVALID_VERIFICATION_LEVEL)
    (asserts! (< (get verification-level zone-data) verification-level) ERR_ALREADY_VERIFIED)
    
    ;; Update verification level
    (map-set safe-zones
      { zone-id: zone-id }
      (merge zone-data {
        verification-level: verification-level,
        verification-by: (some tx-sender),
        verification-block: (some stacks-block-height),
        last-updated-block: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Update safe zone status and occupancy
(define-public (update-safe-zone-status (zone-id uint) (new-status (string-ascii 32)) (current-occupancy uint))
  (let
    (
      (zone-data (unwrap! (map-get? safe-zones { zone-id: zone-id }) ERR_SAFE_ZONE_NOT_FOUND))
      (log-count-data (default-to { count: u0 } (map-get? zone-occupancy-log-count { zone-id: zone-id })))
      (new-log-id (+ (get count log-count-data) u1))
    )
    (asserts! (is-zone-manager zone-id tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (<= current-occupancy (get capacity zone-data)) ERR_ZONE_FULL)
    (asserts! (is-valid-status new-status) ERR_INVALID_CAPACITY)
    
    ;; Update zone status and occupancy
    (map-set safe-zones
      { zone-id: zone-id }
      (merge zone-data {
        current-occupancy: current-occupancy,
        status: new-status,
        last-updated-block: stacks-block-height
      })
    )
    
    ;; Log occupancy change
    (map-set zone-occupancy-log
      { zone-id: zone-id, log-id: new-log-id }
      {
        occupancy: current-occupancy,
        timestamp-block: stacks-block-height,
        reported-by: tx-sender
      }
    )
    
    ;; Update log count
    (map-set zone-occupancy-log-count
      { zone-id: zone-id }
      { count: new-log-id }
    )
    
    (ok true)
  )
)

;; Rate a safe zone
(define-public (rate-safe-zone (zone-id uint) (rating uint) (comment (string-ascii 256)))
  (let
    (
      (zone-data (unwrap! (map-get? safe-zones { zone-id: zone-id }) ERR_SAFE_ZONE_NOT_FOUND))
      (existing-rating (map-get? zone-ratings { zone-id: zone-id, rater: tx-sender }))
    )
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
    (asserts! (>= (get verification-level zone-data) VERIFICATION_COMMUNITY) ERR_INSUFFICIENT_VERIFICATION_LEVEL)
    
    ;; Check if user already rated this zone
    (match existing-rating
      old-rating
      (let
        (
          (old-rating-value (get rating old-rating))
          (new-rating-sum (+ (- (get rating-sum zone-data) old-rating-value) rating))
        )
        ;; Update existing rating
        (map-set zone-ratings
          { zone-id: zone-id, rater: tx-sender }
          {
            rating: rating,
            comment: comment,
            rating-block: stacks-block-height
          }
        )
        
        ;; Update zone rating sum (don't change count)
        (map-set safe-zones
          { zone-id: zone-id }
          (merge zone-data {
            rating-sum: new-rating-sum,
            last-updated-block: stacks-block-height
          })
        )
      )
      ;; New rating
      (begin
        (map-set zone-ratings
          { zone-id: zone-id, rater: tx-sender }
          {
            rating: rating,
            comment: comment,
            rating-block: stacks-block-height
          }
        )
        
        ;; Update zone rating sum and count
        (map-set safe-zones
          { zone-id: zone-id }
          (merge zone-data {
            rating-sum: (+ (get rating-sum zone-data) rating),
            rating-count: (+ (get rating-count zone-data) u1),
            last-updated-block: stacks-block-height
          })
        )
      )
    )
    
    (ok true)
  )
)

;; Add verified authority
(define-public (add-verified-authority (authority principal) (verification-level uint) (jurisdiction (string-ascii 128)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (and (>= verification-level VERIFICATION_COMMUNITY) (<= verification-level VERIFICATION_MILITARY)) ERR_INVALID_VERIFICATION_LEVEL)
    
    (map-set verified-authorities
      { authority: authority }
      {
        authorized: true,
        verification-level: verification-level,
        jurisdiction: jurisdiction
      }
    )
    
    (ok true)
  )
)

;; Emergency pause/resume contract
(define-public (set-contract-status (active bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set contract-active active)
    (ok active)
  )
)

;; read only functions

;; Get safe zone information
(define-read-only (get-safe-zone-info (zone-id uint))
  (map-get? safe-zones { zone-id: zone-id })
)

;; Get safe zone rating
(define-read-only (get-safe-zone-rating (zone-id uint))
  (match (map-get? safe-zones { zone-id: zone-id })
    zone-data
    (if (> (get rating-count zone-data) u0)
      (some (/ (get rating-sum zone-data) (get rating-count zone-data)))
      none
    )
    none
  )
)

;; Find available safe zones in geographic area
(define-read-only (find-available-zones-in-area (center-lat uint) (center-long uint) (radius uint))
  (let
    (
      (lat-min (if (> center-lat radius) (- center-lat radius) u0))
      (lat-max (+ center-lat radius))
      (long-min (if (> center-long radius) (- center-long radius) u0))
      (long-max (+ center-long radius))
    )
    ;; In a real implementation, this would iterate through zones in the geographic area
    ;; For now, return the count of zones in the target sector
    (map-get? geographic-zones 
      { latitude-sector: (/ center-lat u100), longitude-sector: (/ center-long u100) }
    )
  )
)

;; Get zone occupancy history
(define-read-only (get-zone-occupancy-log (zone-id uint) (log-id uint))
  (map-get? zone-occupancy-log { zone-id: zone-id, log-id: log-id })
)

;; Get total safe zones count
(define-read-only (get-total-safe-zones)
  (var-get total-safe-zones)
)

;; Check if user is zone manager (owner or verified authority)
(define-read-only (is-zone-manager (zone-id uint) (user principal))
  (match (map-get? safe-zones { zone-id: zone-id })
    zone-data
    (or
      (is-eq (get owner zone-data) user)
      (is-some (map-get? verified-authorities { authority: user }))
    )
    false
  )
)

;; Check if authority is verified
(define-read-only (is-verified-authority (authority principal))
  (default-to false (get authorized (map-get? verified-authorities { authority: authority })))
)

;; private functions

;; Validate safe zone category
(define-private (is-valid-category (category (string-ascii 32)))
  (or
    (is-eq category CATEGORY_PUBLIC_BUILDING)
    (or
      (is-eq category CATEGORY_MEDICAL_FACILITY)
      (or
        (is-eq category CATEGORY_PRIVATE_RESIDENCE)
        (or
          (is-eq category CATEGORY_COMMERCIAL_SPACE)
          (is-eq category CATEGORY_OUTDOOR_AREA)
        )
      )
    )
  )
)

;; Validate safe zone status
(define-private (is-valid-status (status (string-ascii 32)))
  (or
    (is-eq status STATUS_ACTIVE)
    (or
      (is-eq status STATUS_INACTIVE)
      (or
        (is-eq status STATUS_MAINTENANCE)
        (or
          (is-eq status STATUS_FULL)
          (is-eq status STATUS_EMERGENCY_ONLY)
        )
      )
    )
  )
)

