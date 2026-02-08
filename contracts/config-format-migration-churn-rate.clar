;; Config Format Migration Churn Rate Tracker
;; Tracks the endless cycle of developers migrating between configuration formats
;; JSON -> YAML -> TOML -> .env -> JSON (and repeat)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-format (err u101))
(define-constant err-migration-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-time (err u104))

;; Format types as string-ascii
(define-constant FORMAT-JSON "json")
(define-constant FORMAT-YAML "yaml")
(define-constant FORMAT-TOML "toml")
(define-constant FORMAT-ENV "env")
(define-constant FORMAT-JSON5 "json5")

;; Shame thresholds
(define-constant SHAME-THRESHOLD-LOW u5)
(define-constant SHAME-THRESHOLD-MEDIUM u10)
(define-constant SHAME-THRESHOLD-HIGH u20)
(define-constant FULL-CIRCLE-BONUS u100)

;; Data Variables
(define-data-var total-migrations uint u0)
(define-data-var total-developers uint u0)
(define-data-var highest-churn-count uint u0)

;; Data Maps
(define-map developer-migrations
  { developer: principal }
  {
    total-count: uint,
    first-format: (string-ascii 10),
    current-format: (string-ascii 10),
    last-migration-time: uint,
    full-circle-count: uint,
    shame-score: uint
  }
)

(define-map migration-history
  { developer: principal, migration-id: uint }
  {
    from-format: (string-ascii 10),
    to-format: (string-ascii 10),
    timestamp: uint,
    reason: (string-ascii 100),
    regret-level: uint
  }
)

(define-map developer-migration-counter
  { developer: principal }
  { counter: uint }
)

(define-map format-popularity
  { format: (string-ascii 10) }
  { adoption-count: uint }
)

(define-map churn-leaderboard
  { rank: uint }
  { developer: principal, migrations: uint }
)

;; Private Functions

(define-private (is-valid-format (format (string-ascii 10)))
  (or
    (is-eq format FORMAT-JSON)
    (or (is-eq format FORMAT-YAML)
      (or (is-eq format FORMAT-TOML)
        (or (is-eq format FORMAT-ENV)
          (is-eq format FORMAT-JSON5))))
  )
)

(define-private (increment-format-popularity (format (string-ascii 10)))
  (let
    (
      (current-count (default-to u0 (get adoption-count (map-get? format-popularity { format: format }))))
    )
    (map-set format-popularity
      { format: format }
      { adoption-count: (+ current-count u1) }
    )
  )
)

(define-private (calculate-shame-score (migration-count uint))
  (if (>= migration-count SHAME-THRESHOLD-HIGH)
    u3
    (if (>= migration-count SHAME-THRESHOLD-MEDIUM)
      u2
      (if (>= migration-count SHAME-THRESHOLD-LOW)
        u1
        u0
      )
    )
  )
)

(define-private (check-full-circle-internal (developer principal) (first-format (string-ascii 10)) (new-format (string-ascii 10)))
  (is-eq first-format new-format)
)

(define-private (get-next-migration-id (developer principal))
  (let
    (
      (current-counter (default-to u0 (get counter (map-get? developer-migration-counter { developer: developer }))))
    )
    (begin
      (map-set developer-migration-counter
        { developer: developer }
        { counter: (+ current-counter u1) }
      )
      current-counter
    )
  )
)

;; Public Functions

(define-public (record-migration (to-format (string-ascii 10)) (reason (string-ascii 100)) (regret-level uint))
  (let
    (
      (developer tx-sender)
      (dev-data (map-get? developer-migrations { developer: developer }))
      (migration-id (get-next-migration-id developer))
      (current-time stacks-block-height)
    )
    (asserts! (is-valid-format to-format) err-invalid-format)
    (asserts! (<= regret-level u10) err-invalid-format)
    
    (match dev-data
      existing-data
      (let
        (
          (from-format (get current-format existing-data))
          (new-total (+ (get total-count existing-data) u1))
          (first-fmt (get first-format existing-data))
          (is-full-circle (check-full-circle-internal developer first-fmt to-format))
          (new-full-circle-count (if is-full-circle (+ (get full-circle-count existing-data) u1) (get full-circle-count existing-data)))
        )
        (begin
          ;; Update migration history
          (map-set migration-history
            { developer: developer, migration-id: migration-id }
            {
              from-format: from-format,
              to-format: to-format,
              timestamp: current-time,
              reason: reason,
              regret-level: regret-level
            }
          )
          
          ;; Update developer stats
          (map-set developer-migrations
            { developer: developer }
            {
              total-count: new-total,
              first-format: first-fmt,
              current-format: to-format,
              last-migration-time: current-time,
              full-circle-count: new-full-circle-count,
              shame-score: (calculate-shame-score new-total)
            }
          )
          
          ;; Update global stats
          (var-set total-migrations (+ (var-get total-migrations) u1))
          (if (> new-total (var-get highest-churn-count))
            (var-set highest-churn-count new-total)
            true
          )
          
          (increment-format-popularity to-format)
          (ok { migration-id: migration-id, full-circle: is-full-circle })
        )
      )
      ;; First migration for this developer
      (begin
        (map-set developer-migrations
          { developer: developer }
          {
            total-count: u1,
            first-format: to-format,
            current-format: to-format,
            last-migration-time: current-time,
            full-circle-count: u0,
            shame-score: u0
          }
        )
        
        (map-set migration-history
          { developer: developer, migration-id: migration-id }
          {
            from-format: "none",
            to-format: to-format,
            timestamp: current-time,
            reason: reason,
            regret-level: regret-level
          }
        )
        
        (var-set total-migrations (+ (var-get total-migrations) u1))
        (var-set total-developers (+ (var-get total-developers) u1))
        (increment-format-popularity to-format)
        (ok { migration-id: migration-id, full-circle: false })
      )
    )
  )
)

(define-public (update-migration-regret (migration-id uint) (new-regret-level uint))
  (let
    (
      (developer tx-sender)
      (migration-data (map-get? migration-history { developer: developer, migration-id: migration-id }))
    )
    (asserts! (<= new-regret-level u10) err-invalid-format)
    (asserts! (is-some migration-data) err-migration-not-found)
    
    (match migration-data
      existing-migration
      (begin
        (map-set migration-history
          { developer: developer, migration-id: migration-id }
          (merge existing-migration { regret-level: new-regret-level })
        )
        (ok true)
      )
      err-migration-not-found
    )
  )
)

;; Read-only Functions

(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-migrations { developer: developer }))
)

(define-read-only (get-migration-details (developer principal) (migration-id uint))
  (ok (map-get? migration-history { developer: developer, migration-id: migration-id }))
)

(define-read-only (get-migration-count (developer principal))
  (ok (default-to u0 (get total-count (map-get? developer-migrations { developer: developer }))))
)

(define-read-only (get-current-format (developer principal))
  (ok (get current-format (map-get? developer-migrations { developer: developer })))
)

(define-read-only (get-full-circle-count (developer principal))
  (ok (default-to u0 (get full-circle-count (map-get? developer-migrations { developer: developer }))))
)

(define-read-only (get-shame-score (developer principal))
  (ok (default-to u0 (get shame-score (map-get? developer-migrations { developer: developer }))))
)

(define-read-only (get-format-popularity (format (string-ascii 10)))
  (ok (default-to u0 (get adoption-count (map-get? format-popularity { format: format }))))
)

(define-read-only (get-global-stats)
  (ok {
    total-migrations: (var-get total-migrations),
    total-developers: (var-get total-developers),
    highest-churn: (var-get highest-churn-count)
  })
)

(define-read-only (calculate-churn-rate (developer principal))
  (let
    (
      (dev-data (map-get? developer-migrations { developer: developer }))
    )
    (match dev-data
      data
      (let
        (
          (migrations (get total-count data))
          (time-span (- stacks-block-height (get last-migration-time data)))
        )
        (ok {
          migrations: migrations,
          time-span: time-span,
          rate: (if (> time-span u0) (/ migrations time-span) u0)
        })
      )
      (ok { migrations: u0, time-span: u0, rate: u0 })
    )
  )
)

(define-read-only (check-full-circle (developer principal))
  (let
    (
      (dev-data (map-get? developer-migrations { developer: developer }))
    )
    (match dev-data
      data
      (ok (> (get full-circle-count data) u0))
      (ok false)
    )
  )
)

(define-read-only (get-shame-level (developer principal))
  (let
    (
      (shame (default-to u0 (get shame-score (map-get? developer-migrations { developer: developer }))))
    )
    (ok
      (if (is-eq shame u3)
        "catastrophic"
        (if (is-eq shame u2)
          "severe"
          (if (is-eq shame u1)
            "moderate"
            "minimal"
          )
        )
      )
    )
  )
)

;; title: config-format-migration-churn-rate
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

