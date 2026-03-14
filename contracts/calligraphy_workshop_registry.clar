;; title: calligraphy_workshop_registry
;; version: 1.0.0
;; summary: Smart contract for Calligraphy Workshop Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var workshop-counter uint u0)
(define-data-var admin principal tx-sender)

(define-map workshops
  { workshop-id: uint }
  {
    name: (string-ascii 100),
    instructor: principal,
    level: (string-ascii 20),
    max-students: uint,
    enrolled-count: uint,
    price: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map workshop-enrollments
  { workshop-id: uint, student: principal }
  {
    enrolled-at: uint,
    completion-status: (string-ascii 20)
  }
)

(define-map instructor-registry
  { instructor: principal }
  {
    name: (string-ascii 100),
    specialization: (string-ascii 100),
    experience-years: uint,
    registered-at: uint
  }
)

(define-public (register-instructor (name (string-ascii 100)) (specialization (string-ascii 100)) (years uint))
  (begin
    (map-set instructor-registry
      { instructor: tx-sender }
      {
        name: name,
        specialization: specialization,
        experience-years: years,
        registered-at: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (create-workshop (name (string-ascii 100)) (level (string-ascii 20)) (max-students uint) (price uint))
  (let ((workshop-id (+ (var-get workshop-counter) u1)))
    (if (is-none (map-get? instructor-registry { instructor: tx-sender }))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set workshops
          { workshop-id: workshop-id }
          {
            name: name,
            instructor: tx-sender,
            level: level,
            max-students: max-students,
            enrolled-count: u0,
            price: price,
            created-at: burn-block-height,
            is-active: true
          }
        )
        (var-set workshop-counter workshop-id)
        (ok workshop-id)
      )
    )
  )
)

(define-public (enroll-student (workshop-id uint))
  (let ((workshop (map-get? workshops { workshop-id: workshop-id })))
    (if (is-none workshop)
      (err ERR-NOT-FOUND)
      (let ((ws (unwrap-panic workshop)))
        (if (>= (get enrolled-count ws) (get max-students ws))
          (err ERR-INVALID-INPUT)
          (begin
            (map-set workshop-enrollments
              { workshop-id: workshop-id, student: tx-sender }
              {
                enrolled-at: burn-block-height,
                completion-status: "enrolled"
              }
            )
            (map-set workshops
              { workshop-id: workshop-id }
              (merge ws { enrolled-count: (+ (get enrolled-count ws) u1) })
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-public (update-completion-status (workshop-id uint) (student principal) (status (string-ascii 20)))
  (let ((workshop (map-get? workshops { workshop-id: workshop-id })))
    (if (is-none workshop)
      (err ERR-NOT-FOUND)
      (let ((ws (unwrap-panic workshop)))
        (if (not (is-eq (get instructor ws) tx-sender))
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set workshop-enrollments
              { workshop-id: workshop-id, student: student }
              {
                enrolled-at: burn-block-height,
                completion-status: status
              }
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-read-only (get-workshop (workshop-id uint))
  (map-get? workshops { workshop-id: workshop-id })
)

(define-read-only (get-instructor-info (instructor principal))
  (map-get? instructor-registry { instructor: instructor })
)

(define-read-only (get-enrollment-status (workshop-id uint) (student principal))
  (map-get? workshop-enrollments { workshop-id: workshop-id, student: student })
)
