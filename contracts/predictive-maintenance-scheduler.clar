;; Predictive Maintenance Scheduler Contract
;; Schedules predictive maintenance based on equipment data analysis,
;; analyzes wear patterns, predicts failure points, and coordinates maintenance activities

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_MAINTENANCE_EXISTS (err u401))
(define-constant ERR_MAINTENANCE_NOT_FOUND (err u402))
(define-constant ERR_EQUIPMENT_NOT_FOUND (err u403))
(define-constant ERR_INVALID_PRIORITY (err u404))
(define-constant ERR_INVALID_STATUS (err u405))
(define-constant ERR_INVALID_DATE (err u406))
(define-constant ERR_TECHNICIAN_NOT_FOUND (err u407))
(define-constant ERR_PATTERN_NOT_FOUND (err u408))

;; Maintenance Status Constants
(define-constant STATUS_SCHEDULED u1)
(define-constant STATUS_IN_PROGRESS u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_CANCELLED u4)
(define-constant STATUS_OVERDUE u5)

;; Priority Levels
(define-constant PRIORITY_LOW u1)
(define-constant PRIORITY_MEDIUM u2)
(define-constant PRIORITY_HIGH u3)
(define-constant PRIORITY_CRITICAL u4)

;; Maintenance Types
(define-constant TYPE_PREVENTIVE u1)
(define-constant TYPE_PREDICTIVE u2)
(define-constant TYPE_CORRECTIVE u3)
(define-constant TYPE_EMERGENCY u4)

;; Data Maps and Variables
(define-map maintenance-schedules
  { maintenance-id: (string-ascii 50) }
  {
    equipment-id: (string-ascii 50),
    maintenance-type: uint,
    scheduled-date: uint,
    estimated-duration: uint,
    priority: uint,
    status: uint,
    description: (string-ascii 200),
    required-parts: (list 10 (string-ascii 50)),
    assigned-technician: principal,
    created-by: principal,
    completed-date: uint,
    actual-duration: uint,
    cost-estimate: uint,
    notes: (string-ascii 300)
  }
)

(define-map wear-patterns
  { pattern-id: (string-ascii 50), equipment-id: (string-ascii 50) }
  {
    component-name: (string-ascii 50),
    wear-rate: uint,
    current-condition: uint,
    predicted-failure-date: uint,
    confidence-score: uint,
    historical-data-points: uint,
    replacement-threshold: uint,
    last-analysis: uint,
    analysis-method: (string-ascii 50)
  }
)

(define-map failure-predictions
  { prediction-id: (string-ascii 50) }
  {
    equipment-id: (string-ascii 50),
    component: (string-ascii 50),
    failure-probability: uint,
    predicted-date: uint,
    risk-level: uint,
    recommended-action: (string-ascii 100),
    confidence-interval: uint,
    data-sources: (list 5 (string-ascii 50)),
    created-at: uint,
    validated: bool
  }
)

(define-map maintenance-history
  { history-id: (string-ascii 50) }
  {
    equipment-id: (string-ascii 50),
    maintenance-id: (string-ascii 50),
    performed-date: uint,
    maintenance-type: uint,
    technician: principal,
    duration: uint,
    parts-used: (list 10 (string-ascii 50)),
    cost: uint,
    effectiveness-score: uint,
    follow-up-required: bool,
    notes: (string-ascii 300)
  }
)

(define-map authorized-technicians
  { technician: principal }
  {
    authorized: bool,
    specializations: (list 10 (string-ascii 50)),
    certification-level: uint,
    registration-date: uint,
    completed-maintenances: uint,
    average-rating: uint
  }
)

(define-map maintenance-analytics
  { equipment-id: (string-ascii 50) }
  {
    total-maintenances: uint,
    average-downtime: uint,
    total-cost: uint,
    mtbf: uint, ;; Mean Time Between Failures
    mttr: uint, ;; Mean Time To Repair
    availability-score: uint,
    last-major-maintenance: uint,
    next-scheduled-maintenance: uint
  }
)

(define-data-var next-maintenance-id uint u1)
(define-data-var next-prediction-id uint u1)
(define-data-var total-scheduled-maintenances uint u0)
(define-data-var total-completed-maintenances uint u0)

;; Private Functions
(define-private (is-authorized (user principal))
  (or (is-eq user CONTRACT_OWNER) (is-authorized-technician user))
)

(define-private (is-authorized-technician (user principal))
  (match (map-get? authorized-technicians { technician: user })
    technician-data (get authorized technician-data)
    false
  )
)

(define-private (validate-priority (priority uint))
  (and (>= priority PRIORITY_LOW) (<= priority PRIORITY_CRITICAL))
)

(define-private (validate-status (status uint))
  (and (>= status STATUS_SCHEDULED) (<= status STATUS_OVERDUE))
)

(define-private (validate-maintenance-type (mtype uint))
  (and (>= mtype TYPE_PREVENTIVE) (<= mtype TYPE_EMERGENCY))
)

(define-private (calculate-mtbf (total-runtime uint) (failure-count uint))
  (if (> failure-count u0)
    (/ total-runtime failure-count)
    u0
  )
)

(define-private (calculate-availability (uptime uint) (total-time uint))
  (if (> total-time u0)
    (/ (* uptime u100) total-time)
    u0
  )
)

(define-private (estimate-maintenance-duration (maintenance-type uint) (equipment-complexity uint))
  (let (
    (base-duration (if (is-eq maintenance-type TYPE_EMERGENCY) u8
                   (if (is-eq maintenance-type TYPE_CORRECTIVE) u6
                   (if (is-eq maintenance-type TYPE_PREDICTIVE) u4
                   u2))))
  )
    (* base-duration (+ u1 (/ equipment-complexity u10)))
  )
)

;; Public Functions

;; Schedule predictive maintenance
(define-public (schedule-maintenance
  (maintenance-id (string-ascii 50))
  (equipment-id (string-ascii 50))
  (maintenance-type uint)
  (scheduled-date uint)
  (priority uint)
  (description (string-ascii 200))
  (required-parts (list 10 (string-ascii 50)))
  )
  (let (
    (estimated-duration (estimate-maintenance-duration maintenance-type u5))
    (cost-estimate (* estimated-duration u50)) ;; Simplified cost calculation
  )
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? maintenance-schedules { maintenance-id: maintenance-id })) ERR_MAINTENANCE_EXISTS)
    (asserts! (validate-priority priority) ERR_INVALID_PRIORITY)
    (asserts! (validate-maintenance-type maintenance-type) ERR_INVALID_PRIORITY)
    (asserts! (> scheduled-date stacks-block-height) ERR_INVALID_DATE)
    
    (map-set maintenance-schedules
      { maintenance-id: maintenance-id }
      {
        equipment-id: equipment-id,
        maintenance-type: maintenance-type,
        scheduled-date: scheduled-date,
        estimated-duration: estimated-duration,
        priority: priority,
        status: STATUS_SCHEDULED,
        description: description,
        required-parts: required-parts,
        assigned-technician: tx-sender,
        created-by: tx-sender,
        completed-date: u0,
        actual-duration: u0,
        cost-estimate: cost-estimate,
        notes: ""
      }
    )
    
    (var-set total-scheduled-maintenances (+ (var-get total-scheduled-maintenances) u1))
    (ok maintenance-id)
  )
)

;; Analyze wear patterns
(define-public (analyze-wear-pattern
  (pattern-id (string-ascii 50))
  (equipment-id (string-ascii 50))
  (component-name (string-ascii 50))
  (wear-rate uint)
  (current-condition uint)
  (replacement-threshold uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (<= current-condition u100) ERR_INVALID_PRIORITY)
    (asserts! (<= wear-rate u100) ERR_INVALID_PRIORITY)
    
    (let (
      (predicted-failure-date (+ stacks-block-height (* (/ (- replacement-threshold current-condition) wear-rate) u100)))
      (confidence-score (if (> wear-rate u5) u85 u60))
    )
      (map-set wear-patterns
        { pattern-id: pattern-id, equipment-id: equipment-id }
        {
          component-name: component-name,
          wear-rate: wear-rate,
          current-condition: current-condition,
          predicted-failure-date: predicted-failure-date,
          confidence-score: confidence-score,
          historical-data-points: u10,
          replacement-threshold: replacement-threshold,
          last-analysis: stacks-block-height,
          analysis-method: "predictive-analytics"
        }
      )
      (ok pattern-id)
    )
  )
)

;; Create failure prediction
(define-public (create-failure-prediction
  (equipment-id (string-ascii 50))
  (component (string-ascii 50))
  (failure-probability uint)
  (predicted-date uint)
  (recommended-action (string-ascii 100))
  )
  (let (
    (prediction-id (uint-to-ascii (var-get next-prediction-id)))
    (risk-level (if (> failure-probability u80) PRIORITY_CRITICAL
                (if (> failure-probability u60) PRIORITY_HIGH
                (if (> failure-probability u40) PRIORITY_MEDIUM
                PRIORITY_LOW))))
  )
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (<= failure-probability u100) ERR_INVALID_PRIORITY)
    
    (map-set failure-predictions
      { prediction-id: prediction-id }
      {
        equipment-id: equipment-id,
        component: component,
        failure-probability: failure-probability,
        predicted-date: predicted-date,
        risk-level: risk-level,
        recommended-action: recommended-action,
        confidence-interval: u85,
        data-sources: (list "sensor-data" "historical-patterns" "ml-model"),
        created-at: stacks-block-height,
        validated: false
      }
    )
    
    (var-set next-prediction-id (+ (var-get next-prediction-id) u1))
    (ok prediction-id)
  )
)

;; Update maintenance status
(define-public (update-maintenance-status
  (maintenance-id (string-ascii 50))
  (new-status uint)
  (notes (string-ascii 300))
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? maintenance-schedules { maintenance-id: maintenance-id })) ERR_MAINTENANCE_NOT_FOUND)
    (asserts! (validate-status new-status) ERR_INVALID_STATUS)
    
    (let (
      (maintenance (unwrap! (map-get? maintenance-schedules { maintenance-id: maintenance-id }) ERR_MAINTENANCE_NOT_FOUND))
    )
      (map-set maintenance-schedules
        { maintenance-id: maintenance-id }
        (merge maintenance {
          status: new-status,
          notes: notes,
          completed-date: (if (is-eq new-status STATUS_COMPLETED) stacks-block-height u0),
          actual-duration: (if (is-eq new-status STATUS_COMPLETED) u4 u0)
        })
      )
      
      ;; Increment completed count if maintenance completed
      (if (is-eq new-status STATUS_COMPLETED)
        (var-set total-completed-maintenances (+ (var-get total-completed-maintenances) u1))
        true
      )
      (ok true)
    )
  )
)

;; Record maintenance history
(define-public (record-maintenance-history
  (history-id (string-ascii 50))
  (equipment-id (string-ascii 50))
  (maintenance-id (string-ascii 50))
  (maintenance-type uint)
  (duration uint)
  (parts-used (list 10 (string-ascii 50)))
  (cost uint)
  (effectiveness-score uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (validate-maintenance-type maintenance-type) ERR_INVALID_PRIORITY)
    (asserts! (<= effectiveness-score u100) ERR_INVALID_PRIORITY)
    
    (map-set maintenance-history
      { history-id: history-id }
      {
        equipment-id: equipment-id,
        maintenance-id: maintenance-id,
        performed-date: stacks-block-height,
        maintenance-type: maintenance-type,
        technician: tx-sender,
        duration: duration,
        parts-used: parts-used,
        cost: cost,
        effectiveness-score: effectiveness-score,
        follow-up-required: (< effectiveness-score u70),
        notes: "Maintenance completed successfully"
      }
    )
    (ok history-id)
  )
)

;; Update maintenance analytics
(define-public (update-maintenance-analytics
  (equipment-id (string-ascii 50))
  (total-maintenances uint)
  (total-cost uint)
  (average-downtime uint)
  (mtbf uint)
  (mttr uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    
    (let (
      (availability (calculate-availability (- u8760 average-downtime) u8760)) ;; 8760 hours per year
    )
      (map-set maintenance-analytics
        { equipment-id: equipment-id }
        {
          total-maintenances: total-maintenances,
          average-downtime: average-downtime,
          total-cost: total-cost,
          mtbf: mtbf,
          mttr: mttr,
          availability-score: availability,
          last-major-maintenance: stacks-block-height,
          next-scheduled-maintenance: (+ stacks-block-height u2000) ;; Estimated next maintenance
        }
      )
      (ok true)
    )
  )
)

;; Register authorized technician
(define-public (register-technician
  (technician principal)
  (specializations (list 10 (string-ascii 50)))
  (certification-level uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set authorized-technicians
      { technician: technician }
      {
        authorized: true,
        specializations: specializations,
        certification-level: certification-level,
        registration-date: stacks-block-height,
        completed-maintenances: u0,
        average-rating: u0
      }
    )
    (ok true)
  )
)

;; Assign technician to maintenance
(define-public (assign-technician
  (maintenance-id (string-ascii 50))
  (technician principal)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? maintenance-schedules { maintenance-id: maintenance-id })) ERR_MAINTENANCE_NOT_FOUND)
    (asserts! (is-authorized-technician technician) ERR_TECHNICIAN_NOT_FOUND)
    
    (let (
      (maintenance (unwrap! (map-get? maintenance-schedules { maintenance-id: maintenance-id }) ERR_MAINTENANCE_NOT_FOUND))
    )
      (map-set maintenance-schedules
        { maintenance-id: maintenance-id }
        (merge maintenance { assigned-technician: technician })
      )
      (ok true)
    )
  )
)

;; Read-only functions
(define-read-only (get-maintenance-schedule (maintenance-id (string-ascii 50)))
  (map-get? maintenance-schedules { maintenance-id: maintenance-id })
)

(define-read-only (get-wear-pattern 
  (pattern-id (string-ascii 50)) 
  (equipment-id (string-ascii 50))
  )
  (map-get? wear-patterns { pattern-id: pattern-id, equipment-id: equipment-id })
)

(define-read-only (get-failure-prediction (prediction-id (string-ascii 50)))
  (map-get? failure-predictions { prediction-id: prediction-id })
)

(define-read-only (get-maintenance-history (history-id (string-ascii 50)))
  (map-get? maintenance-history { history-id: history-id })
)

(define-read-only (get-maintenance-analytics (equipment-id (string-ascii 50)))
  (map-get? maintenance-analytics { equipment-id: equipment-id })
)

(define-read-only (get-technician-info (technician principal))
  (map-get? authorized-technicians { technician: technician })
)

(define-read-only (get-total-scheduled-maintenances)
  (var-get total-scheduled-maintenances)
)

(define-read-only (get-total-completed-maintenances)
  (var-get total-completed-maintenances)
)

(define-read-only (get-maintenance-efficiency)
  (let (
    (scheduled (var-get total-scheduled-maintenances))
    (completed (var-get total-completed-maintenances))
  )
    (if (> scheduled u0)
      (/ (* completed u100) scheduled)
      u0
    )
  )
)

;; Helper function to convert int to string (simplified)
(define-private (uint-to-ascii (value uint))
  (if (is-eq value u0) "0"
  (if (is-eq value u1) "1"
  (if (is-eq value u2) "2"
  (if (is-eq value u3) "3"
  (if (is-eq value u4) "4"
  (if (is-eq value u5) "5"
  "6"))))))
)
