;; Legal Aid Case Management - Case Coordinator
;; Manage client intake, assign attorneys, track case progress, schedule hearings, document outcomes, and measure legal impact

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-capacity-exceeded (err u105))
(define-constant err-invalid-status (err u106))

;; Data Variables
(define-data-var case-nonce uint u0)
(define-data-var client-nonce uint u0)
(define-data-var hearing-nonce uint u0)
(define-data-var total-cases-served uint u0)
(define-data-var total-clients-helped uint u0)
(define-data-var total-hours-logged uint u0)

;; Data Maps
(define-map cases
  { case-id: uint }
  {
    client-id: uint,
    attorney: (optional principal),
    case-type: (string-utf8 100),
    description: (string-utf8 500),
    status: (string-ascii 20),
    priority: uint,
    filed-at: uint,
    assigned-at: (optional uint),
    outcome: (optional (string-utf8 500)),
    closed-at: (optional uint),
    hours-worked: uint
  }
)

(define-map clients
  { client-id: uint }
  {
    principal: principal,
    name: (string-utf8 200),
    contact: (string-utf8 100),
    income-level: (string-ascii 20),
    case-type-needed: (string-utf8 100),
    intake-date: uint,
    eligibility-verified: bool,
    total-cases: uint
  }
)

(define-map attorneys
  { attorney: principal }
  {
    name: (string-utf8 200),
    specialization: (string-utf8 100),
    license-number: (string-ascii 50),
    active-cases: uint,
    total-cases: uint,
    max-cases: uint,
    total-hours: uint,
    verified: bool,
    registered-at: uint
  }
)

(define-map hearings
  { hearing-id: uint }
  {
    case-id: uint,
    hearing-type: (string-utf8 50),
    scheduled-date: uint,
    location: (string-utf8 200),
    status: (string-ascii 20),
    outcome: (optional (string-utf8 500)),
    created-by: principal,
    created-at: uint
  }
)

(define-map case-notes
  { case-id: uint, note-id: uint }
  {
    author: principal,
    content: (string-utf8 1000),
    note-type: (string-ascii 30),
    created-at: uint
  }
)

(define-map case-note-counter
  { case-id: uint }
  { count: uint }
)

(define-map attorney-case-assignments
  { attorney: principal, case-id: uint }
  { assigned-at: uint, status: (string-ascii 20) }
)

;; Read-only functions
(define-read-only (get-case (case-id uint))
  (map-get? cases { case-id: case-id })
)

(define-read-only (get-client (client-id uint))
  (map-get? clients { client-id: client-id })
)

(define-read-only (get-attorney (attorney principal))
  (map-get? attorneys { attorney: attorney })
)

(define-read-only (get-hearing (hearing-id uint))
  (map-get? hearings { hearing-id: hearing-id })
)

(define-read-only (get-case-note (case-id uint) (note-id uint))
  (map-get? case-notes { case-id: case-id, note-id: note-id })
)

(define-read-only (get-organization-metrics)
  (ok {
    total-cases: (var-get total-cases-served),
    total-clients: (var-get total-clients-helped),
    total-hours: (var-get total-hours-logged),
    current-open-cases: (var-get case-nonce)
  })
)

(define-read-only (get-attorney-stats (attorney principal))
  (let
    ((attorney-data (unwrap! (map-get? attorneys { attorney: attorney }) err-not-found)))
    (ok {
      active-cases: (get active-cases attorney-data),
      total-cases: (get total-cases attorney-data),
      total-hours: (get total-hours attorney-data),
      capacity-available: (- (get max-cases attorney-data) (get active-cases attorney-data)),
      verified: (get verified attorney-data)
    })
  )
)

(define-read-only (is-attorney-available (attorney principal))
  (match (map-get? attorneys { attorney: attorney })
    attorney-data (ok (and 
      (get verified attorney-data)
      (< (get active-cases attorney-data) (get max-cases attorney-data))
    ))
    (ok false)
  )
)

;; Administrative functions
(define-public (verify-attorney (attorney principal))
  (let
    ((attorney-data (unwrap! (map-get? attorneys { attorney: attorney }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (ok (map-set attorneys
      { attorney: attorney }
      (merge attorney-data { verified: true })
    ))
  )
)

(define-public (verify-client-eligibility (client-id uint))
  (let
    ((client-data (unwrap! (map-get? clients { client-id: client-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (ok (map-set clients
      { client-id: client-id }
      (merge client-data { eligibility-verified: true })
    ))
  )
)

;; Public functions - Attorney Management
(define-public (register-attorney
  (name (string-utf8 200))
  (specialization (string-utf8 100))
  (license-number (string-ascii 50))
  (max-cases uint)
)
  (begin
    (asserts! (is-none (map-get? attorneys { attorney: tx-sender })) err-already-exists)
    (asserts! (> max-cases u0) err-invalid-input)
    (ok (map-set attorneys
      { attorney: tx-sender }
      {
        name: name,
        specialization: specialization,
        license-number: license-number,
        active-cases: u0,
        total-cases: u0,
        max-cases: max-cases,
        total-hours: u0,
        verified: false,
        registered-at: block-height
      }
    ))
  )
)

(define-public (update-attorney-capacity (new-max-cases uint))
  (let
    ((attorney-data (unwrap! (map-get? attorneys { attorney: tx-sender }) err-not-found)))
    (asserts! (>= new-max-cases (get active-cases attorney-data)) err-invalid-input)
    (ok (map-set attorneys
      { attorney: tx-sender }
      (merge attorney-data { max-cases: new-max-cases })
    ))
  )
)

(define-public (record-hours (case-id uint) (hours uint))
  (let
    (
      (case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found))
      (attorney-data (unwrap! (map-get? attorneys { attorney: tx-sender }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get attorney case-data)) err-unauthorized)
    (map-set cases
      { case-id: case-id }
      (merge case-data { hours-worked: (+ (get hours-worked case-data) hours) })
    )
    (map-set attorneys
      { attorney: tx-sender }
      (merge attorney-data { total-hours: (+ (get total-hours attorney-data) hours) })
    )
    (var-set total-hours-logged (+ (var-get total-hours-logged) hours))
    (ok true)
  )
)

;; Public functions - Client Management
(define-public (register-client
  (name (string-utf8 200))
  (contact (string-utf8 100))
  (income-level (string-ascii 20))
  (case-type-needed (string-utf8 100))
)
  (let
    ((client-id (var-get client-nonce)))
    (map-set clients
      { client-id: client-id }
      {
        principal: tx-sender,
        name: name,
        contact: contact,
        income-level: income-level,
        case-type-needed: case-type-needed,
        intake-date: block-height,
        eligibility-verified: false,
        total-cases: u0
      }
    )
    (var-set client-nonce (+ client-id u1))
    (var-set total-clients-helped (+ (var-get total-clients-helped) u1))
    (ok client-id)
  )
)

;; Public functions - Case Management
(define-public (create-case
  (client-id uint)
  (case-type (string-utf8 100))
  (description (string-utf8 500))
  (priority uint)
)
  (let
    (
      (client-data (unwrap! (map-get? clients { client-id: client-id }) err-not-found))
      (case-id (var-get case-nonce))
    )
    (asserts! (get eligibility-verified client-data) err-unauthorized)
    (asserts! (<= priority u5) err-invalid-input)
    (map-set cases
      { case-id: case-id }
      {
        client-id: client-id,
        attorney: none,
        case-type: case-type,
        description: description,
        status: "intake",
        priority: priority,
        filed-at: block-height,
        assigned-at: none,
        outcome: none,
        closed-at: none,
        hours-worked: u0
      }
    )
    (map-set clients
      { client-id: client-id }
      (merge client-data { total-cases: (+ (get total-cases client-data) u1) })
    )
    (var-set case-nonce (+ case-id u1))
    (var-set total-cases-served (+ (var-get total-cases-served) u1))
    (ok case-id)
  )
)

(define-public (assign-attorney (case-id uint) (attorney principal))
  (let
    (
      (case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found))
      (attorney-data (unwrap! (map-get? attorneys { attorney: attorney }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (get verified attorney-data) err-unauthorized)
    (asserts! (< (get active-cases attorney-data) (get max-cases attorney-data)) err-capacity-exceeded)
    (asserts! (is-eq (get status case-data) "intake") err-invalid-status)
    (map-set cases
      { case-id: case-id }
      (merge case-data {
        attorney: (some attorney),
        status: "assigned",
        assigned-at: (some block-height)
      })
    )
    (map-set attorneys
      { attorney: attorney }
      (merge attorney-data {
        active-cases: (+ (get active-cases attorney-data) u1),
        total-cases: (+ (get total-cases attorney-data) u1)
      })
    )
    (map-set attorney-case-assignments
      { attorney: attorney, case-id: case-id }
      { assigned-at: block-height, status: "active" }
    )
    (ok true)
  )
)

(define-public (update-case-status (case-id uint) (new-status (string-ascii 20)))
  (let
    ((case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found)))
    (asserts! (is-eq (some tx-sender) (get attorney case-data)) err-unauthorized)
    (ok (map-set cases
      { case-id: case-id }
      (merge case-data { status: new-status })
    ))
  )
)

(define-public (close-case (case-id uint) (outcome (string-utf8 500)))
  (let
    (
      (case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found))
      (attorney (unwrap! (get attorney case-data) err-not-found))
      (attorney-data (unwrap! (map-get? attorneys { attorney: attorney }) err-not-found))
    )
    (asserts! (is-eq tx-sender attorney) err-unauthorized)
    (asserts! (not (is-eq (get status case-data) "closed")) err-invalid-status)
    (map-set cases
      { case-id: case-id }
      (merge case-data {
        status: "closed",
        outcome: (some outcome),
        closed-at: (some block-height)
      })
    )
    (map-set attorneys
      { attorney: attorney }
      (merge attorney-data { active-cases: (- (get active-cases attorney-data) u1) })
    )
    (map-set attorney-case-assignments
      { attorney: attorney, case-id: case-id }
      { assigned-at: (unwrap! (get assigned-at case-data) err-not-found), status: "closed" }
    )
    (ok true)
  )
)

;; Public functions - Hearing Management
(define-public (schedule-hearing
  (case-id uint)
  (hearing-type (string-utf8 50))
  (scheduled-date uint)
  (location (string-utf8 200))
)
  (let
    (
      (case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found))
      (hearing-id (var-get hearing-nonce))
    )
    (asserts! (is-eq (some tx-sender) (get attorney case-data)) err-unauthorized)
    (map-set hearings
      { hearing-id: hearing-id }
      {
        case-id: case-id,
        hearing-type: hearing-type,
        scheduled-date: scheduled-date,
        location: location,
        status: "scheduled",
        outcome: none,
        created-by: tx-sender,
        created-at: block-height
      }
    )
    (var-set hearing-nonce (+ hearing-id u1))
    (ok hearing-id)
  )
)

(define-public (update-hearing-outcome (hearing-id uint) (outcome (string-utf8 500)))
  (let
    (
      (hearing-data (unwrap! (map-get? hearings { hearing-id: hearing-id }) err-not-found))
      (case-data (unwrap! (map-get? cases { case-id: (get case-id hearing-data) }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get attorney case-data)) err-unauthorized)
    (ok (map-set hearings
      { hearing-id: hearing-id }
      (merge hearing-data {
        outcome: (some outcome),
        status: "completed"
      })
    ))
  )
)

;; Public functions - Case Notes
(define-public (add-case-note
  (case-id uint)
  (content (string-utf8 1000))
  (note-type (string-ascii 30))
)
  (let
    (
      (case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found))
      (note-count (default-to { count: u0 } (map-get? case-note-counter { case-id: case-id })))
      (note-id (get count note-count))
    )
    (asserts! (is-eq (some tx-sender) (get attorney case-data)) err-unauthorized)
    (map-set case-notes
      { case-id: case-id, note-id: note-id }
      {
        author: tx-sender,
        content: content,
        note-type: note-type,
        created-at: block-height
      }
    )
    (map-set case-note-counter
      { case-id: case-id }
      { count: (+ note-id u1) }
    )
    (ok note-id)
  )
)
