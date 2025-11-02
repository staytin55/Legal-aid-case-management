;; Legal Aid Case Management - Case Coordinator
;; Manage client intake, assign attorneys, track case progress, schedule hearings, document outcomes

;; Constants
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))

;; Data Variables
(define-data-var case-nonce uint u0)
(define-data-var client-nonce uint u0)

;; Data Maps
(define-map cases
  { case-id: uint }
  {
    client-id: uint,
    attorney: principal,
    case-type: (string-utf8 100),
    status: (string-ascii 20),
    priority: (string-ascii 20),
    filed-at: uint,
    hearing-date: (optional uint),
    outcome: (optional (string-utf8 500)),
    closed-at: (optional uint)
  }
)

(define-map clients
  { client-id: uint }
  {
    name: (string-utf8 200),
    contact: (string-utf8 100),
    income-level: (string-ascii 20),
    case-type-needed: (string-utf8 100),
    intake-date: uint,
    assigned: bool
  }
)

(define-map attorneys
  { attorney: principal }
  {
    name: (string-utf8 200),
    specialization: (string-utf8 100),
    active-cases: uint,
    max-cases: uint,
    verified: bool
  }
)

(define-map case-notes
  { case-id: uint, note-id: uint }
  {
    author: principal,
    content: (string-utf8 1000),
    created-at: uint
  }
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

;; Public functions
(define-public (register-attorney
  (name (string-utf8 200))
  (specialization (string-utf8 100))
  (max-cases uint)
)
  (ok (map-set attorneys
    { attorney: tx-sender }
    {
      name: name,
      specialization: specialization,
      active-cases: u0,
      max-cases: max-cases,
      verified: false
    }
  ))
)

(define-public (intake-client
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
        name: name,
        contact: contact,
        income-level: income-level,
        case-type-needed: case-type-needed,
        intake-date: block-height,
        assigned: false
      }
    )
    (var-set client-nonce (+ client-id u1))
    (ok client-id)
  )
)

(define-public (create-case
  (client-id uint)
  (case-type (string-utf8 100))
  (priority (string-ascii 20))
)
  (let
    (
      (client-data (unwrap! (map-get? clients { client-id: client-id }) err-not-found))
      (attorney-data (unwrap! (map-get? attorneys { attorney: tx-sender }) err-not-found))
      (case-id (var-get case-nonce))
    )
    (asserts! (get verified attorney-data) err-unauthorized)
    (asserts! (< (get active-cases attorney-data) (get max-cases attorney-data)) err-invalid-input)
    (map-set cases
      { case-id: case-id }
      {
        client-id: client-id,
        attorney: tx-sender,
        case-type: case-type,
        status: "open",
        priority: priority,
        filed-at: block-height,
        hearing-date: none,
        outcome: none,
        closed-at: none
      }
    )
    (map-set clients
      { client-id: client-id }
      (merge client-data { assigned: true })
    )
    (map-set attorneys
      { attorney: tx-sender }
      (merge attorney-data { active-cases: (+ (get active-cases attorney-data) u1) })
    )
    (var-set case-nonce (+ case-id u1))
    (ok case-id)
  )
)

(define-public (schedule-hearing (case-id uint) (hearing-date uint))
  (let
    ((case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get attorney case-data)) err-unauthorized)
    (ok (map-set cases
      { case-id: case-id }
      (merge case-data { hearing-date: (some hearing-date) })
    ))
  )
)

(define-public (close-case (case-id uint) (outcome (string-utf8 500)))
  (let
    (
      (case-data (unwrap! (map-get? cases { case-id: case-id }) err-not-found))
      (attorney-data (unwrap! (map-get? attorneys { attorney: (get attorney case-data) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get attorney case-data)) err-unauthorized)
    (map-set cases
      { case-id: case-id }
      (merge case-data {
        status: "closed",
        outcome: (some outcome),
        closed-at: (some block-height)
      })
    )
    (ok (map-set attorneys
      { attorney: (get attorney case-data) }
      (merge attorney-data { active-cases: (- (get active-cases attorney-data) u1) })
    ))
  )
)
