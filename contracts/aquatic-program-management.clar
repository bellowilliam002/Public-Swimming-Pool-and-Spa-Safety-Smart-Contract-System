;; Aquatic Program Management Contract
;; Manages swimming lessons, water aerobics, and other pool programs

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-PROGRAM-NOT-FOUND (err u501))
(define-constant ERR-INSTRUCTOR-NOT-FOUND (err u502))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u503))
(define-constant ERR-INVALID-INPUT (err u504))
(define-constant ERR-PROGRAM-FULL (err u505))
(define-constant ERR-ALREADY-REGISTERED (err u506))

;; Data Variables
(define-data-var next-program-id uint u1)
(define-data-var next-instructor-id uint u1)
(define-data-var next-participant-id uint u1)
(define-data-var next-session-id uint u1)

;; Data Maps
(define-map programs
  { program-id: uint }
  {
    name: (string-ascii 100),
    program-type: (string-ascii 50),
    description: (string-ascii 300),
    age-group: (string-ascii 50),
    skill-level: (string-ascii 30),
    max-participants: uint,
    duration-weeks: uint,
    sessions-per-week: uint,
    cost: uint,
    active: bool,
    created-at: uint
  }
)

(define-map instructors
  { instructor-id: uint }
  {
    name: (string-ascii 100),
    employee-id: (string-ascii 50),
    certifications: (string-ascii 200),
    specializations: (string-ascii 200),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    hire-date: uint,
    active: bool
  }
)

(define-map participants
  { participant-id: uint }
  {
    name: (string-ascii 100),
    age: uint,
    guardian-name: (string-ascii 100),
    guardian-phone: (string-ascii 20),
    guardian-email: (string-ascii 100),
    medical-notes: (string-ascii 300),
    skill-level: (string-ascii 30),
    registration-date: uint,
    active: bool
  }
)

(define-map program-sessions
  { session-id: uint }
  {
    program-id: uint,
    instructor-id: uint,
    pool-id: uint,
    session-date: uint,
    start-time: uint,
    end-time: uint,
    current-enrollment: uint,
    max-enrollment: uint,
    status: (string-ascii 20)
  }
)

(define-map program-enrollments
  { program-id: uint, participant-id: uint }
  {
    enrollment-date: uint,
    payment-status: (string-ascii 20),
    attendance-count: uint,
    progress-level: (string-ascii 30),
    completion-status: (string-ascii 20),
    notes: (string-ascii 300)
  }
)

(define-map session-attendance
  { session-id: uint, participant-id: uint }
  {
    attended: bool,
    performance-rating: uint,
    instructor-notes: (string-ascii 200),
    recorded-by: (string-ascii 100),
    recorded-at: uint
  }
)

;; Authorization Maps
(define-map authorized-instructors principal bool)
(define-map authorized-coordinators principal bool)
(define-map authorized-admins principal bool)

;; Initialize contract owner as admin
(map-set authorized-admins CONTRACT-OWNER true)

;; Public Functions

;; Create a new program
(define-public (create-program
  (name (string-ascii 100))
  (program-type (string-ascii 50))
  (description (string-ascii 300))
  (age-group (string-ascii 50))
  (skill-level (string-ascii 30))
  (max-participants uint)
  (duration-weeks uint)
  (sessions-per-week uint)
  (cost uint)
)
  (let ((program-id (var-get next-program-id)))
    (asserts! (is-authorized-coordinator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> max-participants u0) ERR-INVALID-INPUT)
    (asserts! (> duration-weeks u0) ERR-INVALID-INPUT)

    (map-set programs
      { program-id: program-id }
      {
        name: name,
        program-type: program-type,
        description: description,
        age-group: age-group,
        skill-level: skill-level,
        max-participants: max-participants,
        duration-weeks: duration-weeks,
        sessions-per-week: sessions-per-week,
        cost: cost,
        active: true,
        created-at: block-height
      }
    )

    (var-set next-program-id (+ program-id u1))
    (ok program-id)
  )
)

;; Register an instructor
(define-public (register-instructor
  (name (string-ascii 100))
  (employee-id (string-ascii 50))
  (certifications (string-ascii 200))
  (specializations (string-ascii 200))
  (phone (string-ascii 20))
  (email (string-ascii 100))
)
  (let ((instructor-id (var-get next-instructor-id)))
    (asserts! (is-authorized-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len employee-id) u0) ERR-INVALID-INPUT)

    (map-set instructors
      { instructor-id: instructor-id }
      {
        name: name,
        employee-id: employee-id,
        certifications: certifications,
        specializations: specializations,
        phone: phone,
        email: email,
        hire-date: block-height,
        active: true
      }
    )

    (map-set authorized-instructors (as-contract tx-sender) true)
    (var-set next-instructor-id (+ instructor-id u1))
    (ok instructor-id)
  )
)

;; Register a participant
(define-public (register-participant
  (name (string-ascii 100))
  (age uint)
  (guardian-name (string-ascii 100))
  (guardian-phone (string-ascii 20))
  (guardian-email (string-ascii 100))
  (medical-notes (string-ascii 300))
  (skill-level (string-ascii 30))
)
  (let ((participant-id (var-get next-participant-id)))
    (asserts! (is-authorized-coordinator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> age u0) ERR-INVALID-INPUT)

    (map-set participants
      { participant-id: participant-id }
      {
        name: name,
        age: age,
        guardian-name: guardian-name,
        guardian-phone: guardian-phone,
        guardian-email: guardian-email,
        medical-notes: medical-notes,
        skill-level: skill-level,
        registration-date: block-height,
        active: true
      }
    )

    (var-set next-participant-id (+ participant-id u1))
    (ok participant-id)
  )
)

;; Schedule a program session
(define-public (schedule-session
  (program-id uint)
  (instructor-id uint)
  (pool-id uint)
  (session-date uint)
  (start-time uint)
  (end-time uint)
  (max-enrollment uint)
)
  (let ((session-id (var-get next-session-id)))
    (asserts! (is-authorized-coordinator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? programs { program-id: program-id })) ERR-PROGRAM-NOT-FOUND)
    (asserts! (is-some (map-get? instructors { instructor-id: instructor-id })) ERR-INSTRUCTOR-NOT-FOUND)
    (asserts! (< start-time end-time) ERR-INVALID-INPUT)

    (map-set program-sessions
      { session-id: session-id }
      {
        program-id: program-id,
        instructor-id: instructor-id,
        pool-id: pool-id,
        session-date: session-date,
        start-time: start-time,
        end-time: end-time,
        current-enrollment: u0,
        max-enrollment: max-enrollment,
        status: "scheduled"
      }
    )

    (var-set next-session-id (+ session-id u1))
    (ok session-id)
  )
)

;; Enroll participant in program
(define-public (enroll-participant (program-id uint) (participant-id uint))
  (let ((program-data (unwrap! (map-get? programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND)))
    (asserts! (is-authorized-coordinator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? participants { participant-id: participant-id })) ERR-PARTICIPANT-NOT-FOUND)
    (asserts! (is-none (map-get? program-enrollments { program-id: program-id, participant-id: participant-id })) ERR-ALREADY-REGISTERED)

    (map-set program-enrollments
      { program-id: program-id, participant-id: participant-id }
      {
        enrollment-date: block-height,
        payment-status: "pending",
        attendance-count: u0,
        progress-level: "beginner",
        completion-status: "enrolled",
        notes: ""
      }
    )
    (ok true)
  )
)

;; Record session attendance
(define-public (record-attendance
  (session-id uint)
  (participant-id uint)
  (attended bool)
  (performance-rating uint)
  (instructor-notes (string-ascii 200))
)
  (begin
    (asserts! (is-authorized-instructor tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? program-sessions { session-id: session-id })) ERR-INVALID-INPUT)
    (asserts! (is-some (map-get? participants { participant-id: participant-id })) ERR-PARTICIPANT-NOT-FOUND)
    (asserts! (<= performance-rating u10) ERR-INVALID-INPUT)

    (map-set session-attendance
      { session-id: session-id, participant-id: participant-id }
      {
        attended: attended,
        performance-rating: performance-rating,
        instructor-notes: instructor-notes,
        recorded-by: "instructor",
        recorded-at: block-height
      }
    )

    ;; Update enrollment attendance count if attended
    (if attended
      (let (
        (session-data (unwrap-panic (map-get? program-sessions { session-id: session-id })))
        (program-id (get program-id session-data))
        (enrollment (unwrap-panic (map-get? program-enrollments { program-id: program-id, participant-id: participant-id })))
      )
        (map-set program-enrollments
          { program-id: program-id, participant-id: participant-id }
          (merge enrollment { attendance-count: (+ (get attendance-count enrollment) u1) })
        )
      )
      true
    )
    (ok true)
  )
)

;; Update participant progress
(define-public (update-progress (program-id uint) (participant-id uint) (progress-level (string-ascii 30)) (notes (string-ascii 300)))
  (let ((enrollment (unwrap! (map-get? program-enrollments { program-id: program-id, participant-id: participant-id }) ERR-INVALID-INPUT)))
    (asserts! (is-authorized-instructor tx-sender) ERR-NOT-AUTHORIZED)

    (map-set program-enrollments
      { program-id: program-id, participant-id: participant-id }
      (merge enrollment { progress-level: progress-level, notes: notes })
    )
    (ok true)
  )
)

;; Complete program
(define-public (complete-program (program-id uint) (participant-id uint) (completion-status (string-ascii 20)))
  (let ((enrollment (unwrap! (map-get? program-enrollments { program-id: program-id, participant-id: participant-id }) ERR-INVALID-INPUT)))
    (asserts! (is-authorized-instructor tx-sender) ERR-NOT-AUTHORIZED)

    (map-set program-enrollments
      { program-id: program-id, participant-id: participant-id }
      (merge enrollment { completion-status: completion-status })
    )
    (ok true)
  )
)

;; Authorization Functions
(define-public (add-authorized-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-admins admin true)
    (ok true)
  )
)

(define-public (add-authorized-coordinator (coordinator principal))
  (begin
    (asserts! (is-authorized-admin tx-sender) ERR-NOT-AUTHORIZED)
    (map-set authorized-coordinators coordinator true)
    (ok true)
  )
)

(define-public (add-authorized-instructor (instructor principal))
  (begin
    (asserts! (is-authorized-coordinator tx-sender) ERR-NOT-AUTHORIZED)
    (map-set authorized-instructors instructor true)
    (ok true)
  )
)

;; Read-only Functions

;; Get program information
(define-read-only (get-program (program-id uint))
  (map-get? programs { program-id: program-id })
)

;; Get instructor information
(define-read-only (get-instructor (instructor-id uint))
  (map-get? instructors { instructor-id: instructor-id })
)

;; Get participant information
(define-read-only (get-participant (participant-id uint))
  (map-get? participants { participant-id: participant-id })
)

;; Get session information
(define-read-only (get-session (session-id uint))
  (map-get? program-sessions { session-id: session-id })
)

;; Get enrollment information
(define-read-only (get-enrollment (program-id uint) (participant-id uint))
  (map-get? program-enrollments { program-id: program-id, participant-id: participant-id })
)

;; Get attendance record
(define-read-only (get-attendance (session-id uint) (participant-id uint))
  (map-get? session-attendance { session-id: session-id, participant-id: participant-id })
)

;; Helper Functions
(define-private (is-authorized-admin (user principal))
  (default-to false (map-get? authorized-admins user))
)

(define-private (is-authorized-coordinator (user principal))
  (default-to false (map-get? authorized-coordinators user))
)

(define-private (is-authorized-instructor (user principal))
  (default-to false (map-get? authorized-instructors user))
)

;; Get next IDs for external reference
(define-read-only (get-next-program-id)
  (var-get next-program-id)
)

(define-read-only (get-next-instructor-id)
  (var-get next-instructor-id)
)

(define-read-only (get-next-participant-id)
  (var-get next-participant-id)
)

(define-read-only (get-next-session-id)
  (var-get next-session-id)
)
