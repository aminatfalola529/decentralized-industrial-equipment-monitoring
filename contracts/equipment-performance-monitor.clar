;; Equipment Performance Monitor Contract
;; Monitors industrial equipment performance, tracks operational metrics,
;; identifies performance anomalies, and optimizes production parameters

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_EQUIPMENT_EXISTS (err u301))
(define-constant ERR_EQUIPMENT_NOT_FOUND (err u302))
(define-constant ERR_INVALID_PERFORMANCE_DATA (err u303))
(define-constant ERR_INVALID_EFFICIENCY (err u304))
(define-constant ERR_INVALID_STATUS (err u305))
(define-constant ERR_SENSOR_NOT_FOUND (err u306))
(define-constant ERR_ALERT_NOT_FOUND (err u307))

;; Equipment Status Constants
(define-constant STATUS_OPERATIONAL u1)
(define-constant STATUS_MAINTENANCE u2)
(define-constant STATUS_OFFLINE u3)
(define-constant STATUS_ERROR u4)

;; Alert Severity Levels
(define-constant SEVERITY_LOW u1)
(define-constant SEVERITY_MEDIUM u2)
(define-constant SEVERITY_HIGH u3)
(define-constant SEVERITY_CRITICAL u4)

;; Data Maps and Variables
(define-map equipment-registry
  { equipment-id: (string-ascii 50) }
  {
    equipment-type: (string-ascii 50),
    manufacturer: (string-ascii 100),
    model: (string-ascii 50),
    installation-date: uint,
    last-maintenance: uint,
    status: uint,
    location: (string-ascii 100),
    specifications: (string-ascii 200),
    operator: principal,
    registered-by: principal
  }
)

(define-map performance-metrics
  { equipment-id: (string-ascii 50), timestamp: uint }
  {
    efficiency-score: uint,
    production-rate: uint,
    energy-consumption: uint,
    temperature: uint,
    vibration-level: uint,
    pressure: uint,
    runtime-hours: uint,
    error-count: uint,
    quality-score: uint,
    recorded-by: principal
  }
)

(define-map sensor-data
  { sensor-id: (string-ascii 50), equipment-id: (string-ascii 50) }
  {
    sensor-type: (string-ascii 50),
    current-value: uint,
    min-threshold: uint,
    max-threshold: uint,
    unit: (string-ascii 20),
    last-reading: uint,
    status: uint,
    calibration-date: uint
  }
)

(define-map performance-alerts
  { alert-id: (string-ascii 50) }
  {
    equipment-id: (string-ascii 50),
    alert-type: (string-ascii 50),
    severity: uint,
    message: (string-ascii 200),
    triggered-at: uint,
    resolved: bool,
    resolved-at: uint,
    resolved-by: principal
  }
)

(define-map authorized-operators
  { operator: principal }
  {
    authorized: bool,
    registration-date: uint,
    access-level: uint,
    equipment-access: (list 20 (string-ascii 50))
  }
)

(define-map optimization-parameters
  { equipment-id: (string-ascii 50) }
  {
    target-efficiency: uint,
    optimal-temperature: uint,
    optimal-pressure: uint,
    max-runtime: uint,
    maintenance-interval: uint,
    performance-baseline: uint,
    last-optimized: uint
  }
)

(define-data-var next-alert-id uint u1)
(define-data-var total-equipment uint u0)
(define-data-var total-alerts uint u0)

;; Private Functions
(define-private (is-authorized (user principal))
  (or (is-eq user CONTRACT_OWNER) (is-authorized-operator user))
)

(define-private (is-authorized-operator (user principal))
  (match (map-get? authorized-operators { operator: user })
    operator-data (get authorized operator-data)
    false
  )
)

(define-private (validate-efficiency (efficiency uint))
  (and (>= efficiency u0) (<= efficiency u100))
)

(define-private (validate-status (status uint))
  (and (>= status STATUS_OPERATIONAL) (<= status STATUS_ERROR))
)

(define-private (validate-severity (severity uint))
  (and (>= severity SEVERITY_LOW) (<= severity SEVERITY_CRITICAL))
)

(define-private (calculate-performance-score 
  (efficiency uint) 
  (production-rate uint) 
  (error-count uint)
  )
  (let (
    (base-score efficiency)
    (production-bonus (/ production-rate u10))
    (error-penalty (* error-count u5))
  )
    (if (> (+ base-score production-bonus) error-penalty)
      (- (+ base-score production-bonus) error-penalty)
      u0
    )
  )
)

(define-private (check-thresholds 
  (value uint) 
  (min-threshold uint) 
  (max-threshold uint)
  )
  (or (< value min-threshold) (> value max-threshold))
)

;; Public Functions

;; Register new industrial equipment
(define-public (register-equipment
  (equipment-id (string-ascii 50))
  (equipment-type (string-ascii 50))
  (manufacturer (string-ascii 100))
  (model (string-ascii 50))
  (location (string-ascii 100))
  (specifications (string-ascii 200))
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? equipment-registry { equipment-id: equipment-id })) ERR_EQUIPMENT_EXISTS)
    (asserts! (> (len equipment-type) u0) ERR_INVALID_PERFORMANCE_DATA)
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      {
        equipment-type: equipment-type,
        manufacturer: manufacturer,
        model: model,
        installation-date: stacks-block-height,
        last-maintenance: u0,
        status: STATUS_OPERATIONAL,
        location: location,
        specifications: specifications,
        operator: tx-sender,
        registered-by: tx-sender
      }
    )
    
    (var-set total-equipment (+ (var-get total-equipment) u1))
    (ok equipment-id)
  )
)

;; Record performance metrics
(define-public (record-performance-metrics
  (equipment-id (string-ascii 50))
  (efficiency-score uint)
  (production-rate uint)
  (energy-consumption uint)
  (temperature uint)
  (vibration-level uint)
  (pressure uint)
  (runtime-hours uint)
  (error-count uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR_EQUIPMENT_NOT_FOUND)
    (asserts! (validate-efficiency efficiency-score) ERR_INVALID_EFFICIENCY)
    
    (let (
      (timestamp stacks-block-height)
      (quality-score (calculate-performance-score efficiency-score production-rate error-count))
    )
      (map-set performance-metrics
        { equipment-id: equipment-id, timestamp: timestamp }
        {
          efficiency-score: efficiency-score,
          production-rate: production-rate,
          energy-consumption: energy-consumption,
          temperature: temperature,
          vibration-level: vibration-level,
          pressure: pressure,
          runtime-hours: runtime-hours,
          error-count: error-count,
          quality-score: quality-score,
          recorded-by: tx-sender
        }
      )
      (ok timestamp)
    )
  )
)

;; Register sensor for equipment
(define-public (register-sensor
  (sensor-id (string-ascii 50))
  (equipment-id (string-ascii 50))
  (sensor-type (string-ascii 50))
  (min-threshold uint)
  (max-threshold uint)
  (unit (string-ascii 20))
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR_EQUIPMENT_NOT_FOUND)
    
    (map-set sensor-data
      { sensor-id: sensor-id, equipment-id: equipment-id }
      {
        sensor-type: sensor-type,
        current-value: u0,
        min-threshold: min-threshold,
        max-threshold: max-threshold,
        unit: unit,
        last-reading: stacks-block-height,
        status: STATUS_OPERATIONAL,
        calibration-date: stacks-block-height
      }
    )
    (ok sensor-id)
  )
)

;; Update sensor reading and check thresholds
(define-public (update-sensor-reading
  (sensor-id (string-ascii 50))
  (equipment-id (string-ascii 50))
  (new-value uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    
    (let (
      (sensor (unwrap! (map-get? sensor-data { sensor-id: sensor-id, equipment-id: equipment-id }) ERR_SENSOR_NOT_FOUND))
      (threshold-breach (check-thresholds new-value (get min-threshold sensor) (get max-threshold sensor)))
    )
      ;; Update sensor data
      (map-set sensor-data
        { sensor-id: sensor-id, equipment-id: equipment-id }
        (merge sensor {
          current-value: new-value,
          last-reading: stacks-block-height
        })
      )
      
      ;; Create alert if threshold breached
      (if threshold-breach
        (let (
          (alert-id (uint-to-string (var-get next-alert-id)))
        )
          (unwrap-panic (create-performance-alert 
            alert-id 
            equipment-id 
            "threshold-breach" 
            SEVERITY_HIGH 
            "Sensor threshold breach detected"))
          (ok { sensor-updated: true, alert-created: true })
        )
        (ok { sensor-updated: true, alert-created: false })
      )
    )
  )
)

;; Create performance alert
(define-public (create-performance-alert
  (alert-id (string-ascii 50))
  (equipment-id (string-ascii 50))
  (alert-type (string-ascii 50))
  (severity uint)
  (message (string-ascii 200))
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR_EQUIPMENT_NOT_FOUND)
    (asserts! (validate-severity severity) ERR_INVALID_PERFORMANCE_DATA)
    
    (map-set performance-alerts
      { alert-id: alert-id }
      {
        equipment-id: equipment-id,
        alert-type: alert-type,
        severity: severity,
        message: message,
        triggered-at: stacks-block-height,
        resolved: false,
        resolved-at: u0,
        resolved-by: tx-sender
      }
    )
    
    (var-set next-alert-id (+ (var-get next-alert-id) u1))
    (var-set total-alerts (+ (var-get total-alerts) u1))
    (ok alert-id)
  )
)

;; Update equipment status
(define-public (update-equipment-status
  (equipment-id (string-ascii 50))
  (new-status uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR_EQUIPMENT_NOT_FOUND)
    (asserts! (validate-status new-status) ERR_INVALID_STATUS)
    
    (let (
      (equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND))
    )
      (map-set equipment-registry
        { equipment-id: equipment-id }
        (merge equipment { status: new-status })
      )
      (ok true)
    )
  )
)

;; Optimize production parameters
(define-public (optimize-production-parameters
  (equipment-id (string-ascii 50))
  (target-efficiency uint)
  (optimal-temperature uint)
  (optimal-pressure uint)
  (maintenance-interval uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? equipment-registry { equipment-id: equipment-id })) ERR_EQUIPMENT_NOT_FOUND)
    (asserts! (validate-efficiency target-efficiency) ERR_INVALID_EFFICIENCY)
    
    (map-set optimization-parameters
      { equipment-id: equipment-id }
      {
        target-efficiency: target-efficiency,
        optimal-temperature: optimal-temperature,
        optimal-pressure: optimal-pressure,
        max-runtime: u2400, ;; 24 hours in units
        maintenance-interval: maintenance-interval,
        performance-baseline: target-efficiency,
        last-optimized: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Register authorized operator
(define-public (register-operator
  (operator principal)
  (access-level uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set authorized-operators
      { operator: operator }
      {
        authorized: true,
        registration-date: stacks-block-height,
        access-level: access-level,
        equipment-access: (list)
      }
    )
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-equipment (equipment-id (string-ascii 50)))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

(define-read-only (get-performance-metrics 
  (equipment-id (string-ascii 50)) 
  (timestamp uint)
  )
  (map-get? performance-metrics { equipment-id: equipment-id, timestamp: timestamp })
)

(define-read-only (get-sensor-data 
  (sensor-id (string-ascii 50)) 
  (equipment-id (string-ascii 50))
  )
  (map-get? sensor-data { sensor-id: sensor-id, equipment-id: equipment-id })
)

(define-read-only (get-alert (alert-id (string-ascii 50)))
  (map-get? performance-alerts { alert-id: alert-id })
)

(define-read-only (get-optimization-parameters (equipment-id (string-ascii 50)))
  (map-get? optimization-parameters { equipment-id: equipment-id })
)

(define-read-only (get-equipment-status (equipment-id (string-ascii 50)))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment-data (some (get status equipment-data))
    none
  )
)

(define-read-only (get-total-equipment)
  (var-get total-equipment)
)

(define-read-only (get-total-alerts)
  (var-get total-alerts)
)

;; Helper function to convert int to string (simplified)
(define-private (uint-to-string (value uint))
  (if (is-eq value u0) "0"
  (if (is-eq value u1) "1"
  (if (is-eq value u2) "2"
  (if (is-eq value u3) "3"
  (if (is-eq value u4) "4"
  (if (is-eq value u5) "5"
  "6"))))))
)
