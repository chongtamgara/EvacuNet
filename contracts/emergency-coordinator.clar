;; title: emergency-coordinator
;; version: 1.0.0
;; summary: Emergency coordination and evacuation management system
;; description: Manages emergency events, evacuee registration, and coordination with safe zones

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_EMERGENCY_NOT_FOUND (err u201))
(define-constant ERR_EMERGENCY_EXISTS (err u202))
(define-constant ERR_EVACUEE_NOT_FOUND (err u203))
(define-constant ERR_EVACUEE_ALREADY_REGISTERED (err u204))
(define-constant ERR_ASSIGNMENT_NOT_FOUND (err u205))
(define-constant ERR_INVALID_COORDINATES (err u206))
(define-constant ERR_INVALID_SEVERITY (err u207))
(define-constant ERR_EMERGENCY_RESOLVED (err u208))
(define-constant ERR_INVALID_STATUS (err u209))
(define-constant ERR_ALERT_NOT_FOUND (err u210))

;; Emergency types
(define-constant EMERGENCY_WILDFIRE "wildfire")
(define-constant EMERGENCY_EARTHQUAKE "earthquake")
(define-constant EMERGENCY_FLOOD "flood")
(define-constant EMERGENCY_HURRICANE "hurricane")
(define-constant EMERGENCY_CHEMICAL "chemical-spill")
(define-constant EMERGENCY_TERRORISM "terrorism")
(define-constant EMERGENCY_PANDEMIC "pandemic")
(define-constant EMERGENCY_INFRASTRUCTURE "infrastructure-failure")

;; Emergency status
(define-constant STATUS_ACTIVE "active")
(define-constant STATUS_MONITORING "monitoring")
(define-constant STATUS_RESOLVED "resolved")
(define-constant STATUS_ESCALATED "escalated")

;; Evacuee status
(define-constant EVACUEE_REGISTERED "registered")
(define-constant EVACUEE_ASSIGNED "assigned")
(define-constant EVACUEE_EN_ROUTE "en-route")
(define-constant EVACUEE_ARRIVED "arrived")
(define-constant EVACUEE_RELOCATED "relocated")

;; Alert priorities
(define-constant ALERT_LOW u1)
(define-constant ALERT_MEDIUM u2)
(define-constant ALERT_HIGH u3)
(define-constant ALERT_CRITICAL u4)

;; Geographic limits
(define-constant MIN_LATITUDE u0)
(define-constant MAX_LATITUDE u18000)
(define-constant MIN_LONGITUDE u0)
(define-constant MAX_LONGITUDE u36000)
(define-constant MAX_RADIUS u1000) ;; Maximum 10 mile radius

;; data vars
(define-data-var total-emergencies uint u0)
(define-data-var next-emergency-id uint u1)
(define-data-var total-evacuees uint u0)
(define-data-var next-evacuee-id uint u1)
(define-data-var next-alert-id uint u1)
(define-data-var next-assignment-id uint u1)

;; data maps
(define-map emergencies
  { emergency-id: uint }
  {
    coordinator: principal,
    name: (string-ascii 128),
    emergency-type: (string-ascii 32),
    center-latitude: uint,
    center-longitude: uint,
    radius: uint,
    severity-level: uint,
    status: (string-ascii 32),
    description: (string-ascii 512),
    declared-block: uint,
    resolved-block: (optional uint),
    affected-population: uint,
    evacuees-registered: uint,
    evacuees-assigned: uint,
    safe-zones-activated: uint
  }
)

(define-map evacuees
  { evacuee-id: uint }
  {
    evacuee-address: principal,
    emergency-id: uint,
    name: (string-ascii 64),
    phone: (string-ascii 32),
    current-latitude: uint,
    current-longitude: uint,
    destination-zone-id: (optional uint),
    special-needs: (string-ascii 256),
    group-size: uint,
    status: (string-ascii 32),
    registration-block: uint,
    assignment-block: (optional uint),
    arrival-block: (optional uint)
  }
)

(define-map safe-zone-assignments
  { assignment-id: uint }
  {
    emergency-id: uint,
    evacuee-id: uint,
    zone-id: uint,
    assignment-block: uint,
    assigned-by: principal,
    priority-level: uint,
    estimated-arrival: uint,
    actual-arrival: (optional uint),
    status: (string-ascii 32)
  }
)

(define-map emergency-alerts
  { alert-id: uint }
  {
    emergency-id: uint,
    alert-type: (string-ascii 32),
    priority: uint,
    title: (string-ascii 128),
    message: (string-ascii 512),
    target-latitude: uint,
    target-longitude: uint,
    radius: uint,
    issued-by: principal,
    issued-block: uint,
    expiry-block: (optional uint),
    acknowledged-count: uint
  }
)

(define-map emergency-coordinators
  { coordinator: principal }
  {
    authorized: bool,
    name: (string-ascii 64),
    organization: (string-ascii 128),
    jurisdiction: (string-ascii 128),
    contact-info: (string-ascii 128)
  }
)

(define-map evacuee-by-address
  { evacuee-address: principal, emergency-id: uint }
  { evacuee-id: uint }
)

(define-map alert-acknowledgments
  { alert-id: uint, acknowledger: principal }
  {
    acknowledged: bool,
    acknowledgment-block: uint
  }
)

;; Communication logs
(define-map communication-logs
  { log-id: uint }
  {
    emergency-id: uint,
    sender: principal,
    recipient: (optional principal),
    message-type: (string-ascii 32),
    content: (string-ascii 512),
    timestamp-block: uint,
    broadcast: bool
  }
)

(define-map communication-log-count
  { emergency-id: uint }
  { count: uint }
)

;; public functions

;; Initialize contract with owner as first coordinator
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set emergency-coordinators
      { coordinator: CONTRACT_OWNER }
      {
        authorized: true,
        name: "System Administrator",
        organization: "EvacuNet",
        jurisdiction: "Global",
        contact-info: "admin@evacunet.org"
      }
    )
    (ok true)
  )
)

;; Declare a new emergency
(define-public (declare-emergency (name (string-ascii 128)) (emergency-type (string-ascii 32))
                                 (center-latitude uint) (center-longitude uint) (radius uint)
                                 (severity-level uint) (description (string-ascii 512))
                                 (affected-population uint))
  (let
    (
      (emergency-id (var-get next-emergency-id))
      (current-block stacks-block-height)
    )
    (asserts! (is-authorized-coordinator tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (> (len name) u0) ERR_INVALID_STATUS)
    (asserts! (is-valid-emergency-type emergency-type) ERR_INVALID_STATUS)
    (asserts! (and (>= center-latitude MIN_LATITUDE) (<= center-latitude MAX_LATITUDE)) ERR_INVALID_COORDINATES)
    (asserts! (and (>= center-longitude MIN_LONGITUDE) (<= center-longitude MAX_LONGITUDE)) ERR_INVALID_COORDINATES)
    (asserts! (and (> radius u0) (<= radius MAX_RADIUS)) ERR_INVALID_COORDINATES)
    (asserts! (and (>= severity-level u1) (<= severity-level u5)) ERR_INVALID_SEVERITY)
    
    ;; Create emergency record
    (map-set emergencies
      { emergency-id: emergency-id }
      {
        coordinator: tx-sender,
        name: name,
        emergency-type: emergency-type,
        center-latitude: center-latitude,
        center-longitude: center-longitude,
        radius: radius,
        severity-level: severity-level,
        status: STATUS_ACTIVE,
        description: description,
        declared-block: current-block,
        resolved-block: none,
        affected-population: affected-population,
        evacuees-registered: u0,
        evacuees-assigned: u0,
        safe-zones-activated: u0
      }
    )
    
    ;; Initialize communication log for emergency
    (map-set communication-log-count
      { emergency-id: emergency-id }
      { count: u0 }
    )
    
    ;; Update counters
    (var-set total-emergencies (+ (var-get total-emergencies) u1))
    (var-set next-emergency-id (+ emergency-id u1))
    
    (ok emergency-id)
  )
)

;; Register an evacuee for an emergency
(define-public (register-evacuee (emergency-id uint) (name (string-ascii 64)) (phone (string-ascii 32))
                                (current-latitude uint) (current-longitude uint)
                                (special-needs (string-ascii 256)) (group-size uint))
  (let
    (
      (evacuee-id (var-get next-evacuee-id))
      (emergency-data (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get status emergency-data) STATUS_ACTIVE) ERR_EMERGENCY_RESOLVED)
    (asserts! (is-none (map-get? evacuee-by-address { evacuee-address: tx-sender, emergency-id: emergency-id })) ERR_EVACUEE_ALREADY_REGISTERED)
    (asserts! (> group-size u0) ERR_INVALID_STATUS)
    (asserts! (and (>= current-latitude MIN_LATITUDE) (<= current-latitude MAX_LATITUDE)) ERR_INVALID_COORDINATES)
    (asserts! (and (>= current-longitude MIN_LONGITUDE) (<= current-longitude MAX_LONGITUDE)) ERR_INVALID_COORDINATES)
    
    ;; Create evacuee record
    (map-set evacuees
      { evacuee-id: evacuee-id }
      {
        evacuee-address: tx-sender,
        emergency-id: emergency-id,
        name: name,
        phone: phone,
        current-latitude: current-latitude,
        current-longitude: current-longitude,
        destination-zone-id: none,
        special-needs: special-needs,
        group-size: group-size,
        status: EVACUEE_REGISTERED,
        registration-block: current-block,
        assignment-block: none,
        arrival-block: none
      }
    )
    
    ;; Create address lookup
    (map-set evacuee-by-address
      { evacuee-address: tx-sender, emergency-id: emergency-id }
      { evacuee-id: evacuee-id }
    )
    
    ;; Update emergency evacuee count
    (map-set emergencies
      { emergency-id: emergency-id }
      (merge emergency-data {
        evacuees-registered: (+ (get evacuees-registered emergency-data) u1)
      })
    )
    
    ;; Update counters
    (var-set total-evacuees (+ (var-get total-evacuees) u1))
    (var-set next-evacuee-id (+ evacuee-id u1))
    
    (ok evacuee-id)
  )
)

;; Assign an evacuee to a safe zone
(define-public (assign-safe-zone (evacuee-id uint) (zone-id uint) (priority-level uint) (estimated-arrival uint))
  (let
    (
      (assignment-id (var-get next-assignment-id))
      (evacuee-data (unwrap! (map-get? evacuees { evacuee-id: evacuee-id }) ERR_EVACUEE_NOT_FOUND))
      (emergency-data (unwrap! (map-get? emergencies { emergency-id: (get emergency-id evacuee-data) }) ERR_EMERGENCY_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (is-authorized-coordinator tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status emergency-data) STATUS_ACTIVE) ERR_EMERGENCY_RESOLVED)
    (asserts! (and (>= priority-level u1) (<= priority-level u5)) ERR_INVALID_SEVERITY)
    
    ;; Create assignment record
    (map-set safe-zone-assignments
      { assignment-id: assignment-id }
      {
        emergency-id: (get emergency-id evacuee-data),
        evacuee-id: evacuee-id,
        zone-id: zone-id,
        assignment-block: current-block,
        assigned-by: tx-sender,
        priority-level: priority-level,
        estimated-arrival: estimated-arrival,
        actual-arrival: none,
        status: EVACUEE_ASSIGNED
      }
    )
    
    ;; Update evacuee status
    (map-set evacuees
      { evacuee-id: evacuee-id }
      (merge evacuee-data {
        destination-zone-id: (some zone-id),
        status: EVACUEE_ASSIGNED,
        assignment-block: (some current-block)
      })
    )
    
    ;; Update emergency assignment count
    (map-set emergencies
      { emergency-id: (get emergency-id evacuee-data) }
      (merge emergency-data {
        evacuees-assigned: (+ (get evacuees-assigned emergency-data) u1)
      })
    )
    
    ;; Update counter
    (var-set next-assignment-id (+ assignment-id u1))
    
    (ok assignment-id)
  )
)

;; Update evacuee status
(define-public (update-evacuation-status (evacuee-id uint) (new-status (string-ascii 32)))
  (let
    (
      (evacuee-data (unwrap! (map-get? evacuees { evacuee-id: evacuee-id }) ERR_EVACUEE_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (or (is-eq tx-sender (get evacuee-address evacuee-data)) (is-authorized-coordinator tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-valid-evacuee-status new-status) ERR_INVALID_STATUS)
    
    ;; Update evacuee status
    (map-set evacuees
      { evacuee-id: evacuee-id }
      (merge evacuee-data {
        status: new-status,
        arrival-block: (if (is-eq new-status EVACUEE_ARRIVED) (some current-block) (get arrival-block evacuee-data))
      })
    )
    
    (ok true)
  )
)

;; Send emergency alert
(define-public (send-emergency-alert (emergency-id uint) (alert-type (string-ascii 32)) (priority uint)
                                    (title (string-ascii 128)) (message (string-ascii 512))
                                    (target-latitude uint) (target-longitude uint) (radius uint)
                                    (expiry-blocks (optional uint)))
  (let
    (
      (alert-id (var-get next-alert-id))
      (emergency-data (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
      (current-block stacks-block-height)
      (expiry-block (match expiry-blocks
        exp-blocks (some (+ current-block exp-blocks))
        none
      ))
    )
    (asserts! (is-authorized-coordinator tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status emergency-data) STATUS_ACTIVE) ERR_EMERGENCY_RESOLVED)
    (asserts! (and (>= priority ALERT_LOW) (<= priority ALERT_CRITICAL)) ERR_INVALID_SEVERITY)
    (asserts! (> (len title) u0) ERR_INVALID_STATUS)
    
    ;; Create alert record
    (map-set emergency-alerts
      { alert-id: alert-id }
      {
        emergency-id: emergency-id,
        alert-type: alert-type,
        priority: priority,
        title: title,
        message: message,
        target-latitude: target-latitude,
        target-longitude: target-longitude,
        radius: radius,
        issued-by: tx-sender,
        issued-block: current-block,
        expiry-block: expiry-block,
        acknowledged-count: u0
      }
    )
    
    ;; Update counter
    (var-set next-alert-id (+ alert-id u1))
    
    (ok alert-id)
  )
)

;; Acknowledge emergency alert
(define-public (acknowledge-alert (alert-id uint))
  (let
    (
      (alert-data (unwrap! (map-get? emergency-alerts { alert-id: alert-id }) ERR_ALERT_NOT_FOUND))
      (current-block stacks-block-height)
    )
    ;; Check if alert is still valid
    (match (get expiry-block alert-data)
      expiry (asserts! (<= current-block expiry) ERR_INVALID_STATUS)
      true
    )
    
    ;; Record acknowledgment
    (map-set alert-acknowledgments
      { alert-id: alert-id, acknowledger: tx-sender }
      {
        acknowledged: true,
        acknowledgment-block: current-block
      }
    )
    
    ;; Update acknowledgment count
    (map-set emergency-alerts
      { alert-id: alert-id }
      (merge alert-data {
        acknowledged-count: (+ (get acknowledged-count alert-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Resolve emergency
(define-public (resolve-emergency (emergency-id uint))
  (let
    (
      (emergency-data (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get coordinator emergency-data)) ERR_NOT_AUTHORIZED)
    (asserts! (not (is-eq (get status emergency-data) STATUS_RESOLVED)) ERR_EMERGENCY_RESOLVED)
    
    ;; Update emergency status
    (map-set emergencies
      { emergency-id: emergency-id }
      (merge emergency-data {
        status: STATUS_RESOLVED,
        resolved-block: (some current-block)
      })
    )
    
    (ok true)
  )
)

;; Add emergency coordinator
(define-public (add-emergency-coordinator (coordinator principal) (name (string-ascii 64))
                                         (organization (string-ascii 128)) (jurisdiction (string-ascii 128))
                                         (contact-info (string-ascii 128)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    
    (map-set emergency-coordinators
      { coordinator: coordinator }
      {
        authorized: true,
        name: name,
        organization: organization,
        jurisdiction: jurisdiction,
        contact-info: contact-info
      }
    )
    
    (ok true)
  )
)

;; read only functions

;; Get emergency information
(define-read-only (get-emergency-info (emergency-id uint))
  (map-get? emergencies { emergency-id: emergency-id })
)

;; Get evacuee information
(define-read-only (get-evacuee-info (evacuee-id uint))
  (map-get? evacuees { evacuee-id: evacuee-id })
)

;; Get safe zone assignment
(define-read-only (get-assignment-info (assignment-id uint))
  (map-get? safe-zone-assignments { assignment-id: assignment-id })
)

;; Get emergency alert
(define-read-only (get-alert-info (alert-id uint))
  (map-get? emergency-alerts { alert-id: alert-id })
)

;; Get total emergencies
(define-read-only (get-total-emergencies)
  (var-get total-emergencies)
)

;; Get total evacuees
(define-read-only (get-total-evacuees)
  (var-get total-evacuees)
)

;; Check if user is authorized coordinator
(define-read-only (is-authorized-coordinator (coordinator principal))
  (default-to false (get authorized (map-get? emergency-coordinators { coordinator: coordinator })))
)

;; Get evacuee by address for specific emergency
(define-read-only (get-evacuee-by-address (evacuee-address principal) (emergency-id uint))
  (map-get? evacuee-by-address { evacuee-address: evacuee-address, emergency-id: emergency-id })
)

;; private functions

;; Validate emergency type
(define-private (is-valid-emergency-type (emergency-type (string-ascii 32)))
  (or
    (is-eq emergency-type EMERGENCY_WILDFIRE)
    (or
      (is-eq emergency-type EMERGENCY_EARTHQUAKE)
      (or
        (is-eq emergency-type EMERGENCY_FLOOD)
        (or
          (is-eq emergency-type EMERGENCY_HURRICANE)
          (or
            (is-eq emergency-type EMERGENCY_CHEMICAL)
            (or
              (is-eq emergency-type EMERGENCY_TERRORISM)
              (or
                (is-eq emergency-type EMERGENCY_PANDEMIC)
                (is-eq emergency-type EMERGENCY_INFRASTRUCTURE)
              )
            )
          )
        )
      )
    )
  )
)

;; Validate evacuee status
(define-private (is-valid-evacuee-status (status (string-ascii 32)))
  (or
    (is-eq status EVACUEE_REGISTERED)
    (or
      (is-eq status EVACUEE_ASSIGNED)
      (or
        (is-eq status EVACUEE_EN_ROUTE)
        (or
          (is-eq status EVACUEE_ARRIVED)
          (is-eq status EVACUEE_RELOCATED)
        )
      )
    )
  )
)

