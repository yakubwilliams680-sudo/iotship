;; IoTShip - Supply Chain IoT Tracker Smart Contract
;; Blockchain-verified sensor data for supply chain tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-data (err u105))
(define-constant err-shipment-completed (err u106))
(define-constant err-not-carrier (err u107))
(define-constant err-invalid-range (err u108))

;; Status constants
(define-constant status-pending u0)
(define-constant status-in-transit u1)
(define-constant status-delivered u2)
(define-constant status-cancelled u3)

;; Sensor data ranges (using fixed-point: multiply by 100)
(define-constant temp-min-celsius -5000)  ;; -50.00C
(define-constant temp-max-celsius 10000)  ;; 100.00C
(define-constant humidity-min u0)         ;; 0%
(define-constant humidity-max u10000)     ;; 100%
(define-constant latitude-min -9000000)   ;; -90.00000 degrees
(define-constant latitude-max 9000000)    ;; 90.00000 degrees
(define-constant longitude-min -18000000) ;; -180.00000 degrees
(define-constant longitude-max 18000000)  ;; 180.00000 degrees

;; Data Variables
(define-data-var shipment-nonce uint u0)
(define-data-var sensor-reading-nonce uint u0)

;; Data Maps

;; Authorized carriers
(define-map authorized-carriers
  principal
  {
    active: bool,
    registered-at: uint,
    name: (string-ascii 100)
  }
)

;; Shipment records
(define-map shipments
  uint
  {
    owner: principal,
    carrier: (optional principal),
    origin: (string-ascii 200),
    destination: (string-ascii 200),
    status: uint,
    created-at: uint,
    updated-at: uint,
    expected-delivery: uint,
    description: (string-ascii 500),
    temp-min-threshold: int,
    temp-max-threshold: int,
    humidity-max-threshold: uint
  }
)

;; Sensor readings
(define-map sensor-readings
  uint
  {
    shipment-id: uint,
    recorded-by: principal,
    timestamp: uint,
    temperature: int,
    humidity: uint,
    latitude: int,
    longitude: int,
    shock-detected: bool,
    shock-intensity: uint,
    notes: (string-ascii 200)
  }
)

;; Shipment sensor reading indices
(define-map shipment-readings-count
  uint
  uint
)

;; Latest readings per shipment
(define-map latest-reading
  uint
  uint
)

;; Alert tracking
(define-map shipment-alerts
  uint
  {
    temp-alerts: uint,
    humidity-alerts: uint,
    shock-alerts: uint,
    last-alert-time: uint
  }
)

;; Read-only functions

;; Check if address is authorized carrier
(define-read-only (is-authorized-carrier (carrier principal))
  (match (map-get? authorized-carriers carrier)
    carrier-data (get active carrier-data)
    false
  )
)

;; Get carrier details
(define-read-only (get-carrier-info (carrier principal))
  (map-get? authorized-carriers carrier)
)

;; Get shipment details
(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipments shipment-id)
)

;; Get sensor reading details
(define-read-only (get-sensor-reading (reading-id uint))
  (map-get? sensor-readings reading-id)
)

;; Get latest reading for shipment
(define-read-only (get-latest-reading (shipment-id uint))
  (match (map-get? latest-reading shipment-id)
    reading-id (map-get? sensor-readings reading-id)
    none
  )
)

;; Get shipment reading count
(define-read-only (get-reading-count (shipment-id uint))
  (default-to u0 (map-get? shipment-readings-count shipment-id))
)

;; Get alert information
(define-read-only (get-alerts (shipment-id uint))
  (map-get? shipment-alerts shipment-id)
)

;; Get current shipment nonce
(define-read-only (get-shipment-nonce)
  (var-get shipment-nonce)
)

;; Get current sensor reading nonce
(define-read-only (get-sensor-reading-nonce)
  (var-get sensor-reading-nonce)
)

;; Check if shipment exists
(define-read-only (shipment-exists (shipment-id uint))
  (is-some (map-get? shipments shipment-id))
)

;; Validate temperature range
(define-read-only (is-valid-temperature (temp int))
  (and (>= temp temp-min-celsius) (<= temp temp-max-celsius))
)

;; Validate humidity range
(define-read-only (is-valid-humidity (humidity uint))
  (and (>= humidity humidity-min) (<= humidity humidity-max))
)

;; Validate latitude
(define-read-only (is-valid-latitude (lat int))
  (and (>= lat latitude-min) (<= lat latitude-max))
)

;; Validate longitude
(define-read-only (is-valid-longitude (lon int))
  (and (>= lon longitude-min) (<= lon longitude-max))
)

;; Public functions

;; Register a new carrier (owner only)
(define-public (register-carrier (carrier principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorized-carriers carrier)) err-already-exists)
    (ok (map-set authorized-carriers carrier {
      active: true,
      registered-at: stacks-block-height,
      name: name
    }))
  )
)

;; Deactivate a carrier (owner only)
(define-public (deactivate-carrier (carrier principal))
  (let
    (
      (carrier-data (unwrap! (map-get? authorized-carriers carrier) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-carriers carrier
      (merge carrier-data { active: false })
    ))
  )
)

;; Reactivate a carrier (owner only)
(define-public (reactivate-carrier (carrier principal))
  (let
    (
      (carrier-data (unwrap! (map-get? authorized-carriers carrier) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-carriers carrier
      (merge carrier-data { active: true })
    ))
  )
)

;; Create a new shipment
(define-public (create-shipment
    (origin (string-ascii 200))
    (destination (string-ascii 200))
    (description (string-ascii 500))
    (expected-delivery uint)
    (temp-min-threshold int)
    (temp-max-threshold int)
    (humidity-max-threshold uint)
  )
  (let
    (
      (shipment-id (var-get shipment-nonce))
    )
    (asserts! (is-valid-temperature temp-min-threshold) err-invalid-range)
    (asserts! (is-valid-temperature temp-max-threshold) err-invalid-range)
    (asserts! (is-valid-humidity humidity-max-threshold) err-invalid-range)
    (asserts! (< temp-min-threshold temp-max-threshold) err-invalid-data)
    (map-set shipments shipment-id {
      owner: tx-sender,
      carrier: none,
      origin: origin,
      destination: destination,
      status: status-pending,
      created-at: stacks-block-height,
      updated-at: stacks-block-height,
      expected-delivery: expected-delivery,
      description: description,
      temp-min-threshold: temp-min-threshold,
      temp-max-threshold: temp-max-threshold,
      humidity-max-threshold: humidity-max-threshold
    })
    (map-set shipment-alerts shipment-id {
      temp-alerts: u0,
      humidity-alerts: u0,
      shock-alerts: u0,
      last-alert-time: u0
    })
    (var-set shipment-nonce (+ shipment-id u1))
    (ok shipment-id)
  )
)

;; Assign carrier to shipment (owner only)
(define-public (assign-carrier (shipment-id uint) (carrier principal))
  (let
    (
      (shipment-data (unwrap! (map-get? shipments shipment-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner shipment-data)) err-unauthorized)
    (asserts! (is-authorized-carrier carrier) err-not-carrier)
    (asserts! (is-eq (get status shipment-data) status-pending) err-invalid-status)
    (ok (map-set shipments shipment-id
      (merge shipment-data {
        carrier: (some carrier),
        updated-at: stacks-block-height
      })
    ))
  )
)

;; Update shipment status
(define-public (update-shipment-status (shipment-id uint) (new-status uint))
  (let
    (
      (shipment-data (unwrap! (map-get? shipments shipment-id) err-not-found))
      (carrier (unwrap! (get carrier shipment-data) err-unauthorized))
    )
    (asserts! (or 
      (is-eq tx-sender (get owner shipment-data))
      (is-eq tx-sender carrier)
    ) err-unauthorized)
    (asserts! (<= new-status status-cancelled) err-invalid-status)
    (asserts! (not (is-eq (get status shipment-data) status-delivered)) err-shipment-completed)
    (asserts! (not (is-eq (get status shipment-data) status-cancelled)) err-shipment-completed)
    (ok (map-set shipments shipment-id
      (merge shipment-data {
        status: new-status,
        updated-at: stacks-block-height
      })
    ))
  )
)

;; Record sensor data
(define-public (record-sensor-data
    (shipment-id uint)
    (temperature int)
    (humidity uint)
    (latitude int)
    (longitude int)
    (shock-detected bool)
    (shock-intensity uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (shipment-data (unwrap! (map-get? shipments shipment-id) err-not-found))
      (carrier (unwrap! (get carrier shipment-data) err-unauthorized))
      (reading-id (var-get sensor-reading-nonce))
      (current-count (default-to u0 (map-get? shipment-readings-count shipment-id)))
      (alerts (default-to 
        { temp-alerts: u0, humidity-alerts: u0, shock-alerts: u0, last-alert-time: u0 }
        (map-get? shipment-alerts shipment-id)
      ))
      (temp-alert (or 
        (< temperature (get temp-min-threshold shipment-data))
        (> temperature (get temp-max-threshold shipment-data))
      ))
      (humidity-alert (> humidity (get humidity-max-threshold shipment-data)))
    )
    (asserts! (is-eq tx-sender carrier) err-not-carrier)
    (asserts! (is-eq (get status shipment-data) status-in-transit) err-invalid-status)
    (asserts! (is-valid-temperature temperature) err-invalid-range)
    (asserts! (is-valid-humidity humidity) err-invalid-range)
    (asserts! (is-valid-latitude latitude) err-invalid-range)
    (asserts! (is-valid-longitude longitude) err-invalid-range)
    
    ;; Store sensor reading
    (map-set sensor-readings reading-id {
      shipment-id: shipment-id,
      recorded-by: tx-sender,
      timestamp: stacks-block-height,
      temperature: temperature,
      humidity: humidity,
      latitude: latitude,
      longitude: longitude,
      shock-detected: shock-detected,
      shock-intensity: shock-intensity,
      notes: notes
    })
    
    ;; Update counts and latest reading
    (map-set shipment-readings-count shipment-id (+ current-count u1))
    (map-set latest-reading shipment-id reading-id)
    
    ;; Update alerts if triggered
    (if (or temp-alert humidity-alert shock-detected)
      (map-set shipment-alerts shipment-id {
        temp-alerts: (if temp-alert (+ (get temp-alerts alerts) u1) (get temp-alerts alerts)),
        humidity-alerts: (if humidity-alert (+ (get humidity-alerts alerts) u1) (get humidity-alerts alerts)),
        shock-alerts: (if shock-detected (+ (get shock-alerts alerts) u1) (get shock-alerts alerts)),
        last-alert-time: stacks-block-height
      })
      true
    )
    
    (var-set sensor-reading-nonce (+ reading-id u1))
    (ok reading-id)
  )
)

;; Cancel shipment (owner only)
(define-public (cancel-shipment (shipment-id uint))
  (let
    (
      (shipment-data (unwrap! (map-get? shipments shipment-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner shipment-data)) err-unauthorized)
    (asserts! (not (is-eq (get status shipment-data) status-delivered)) err-shipment-completed)
    (asserts! (not (is-eq (get status shipment-data) status-cancelled)) err-shipment-completed)
    (ok (map-set shipments shipment-id
      (merge shipment-data {
        status: status-cancelled,
        updated-at: stacks-block-height
      })
    ))
  )
)

;; title: iot-tracker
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

