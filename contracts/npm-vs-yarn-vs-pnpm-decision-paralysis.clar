;; Package Manager Decision Paralysis Tracker
;; Monitors time developers spend researching npm vs yarn vs pnpm
;; instead of actually writing code

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-package-manager (err u201))
(define-constant err-session-not-found (err u202))
(define-constant err-session-already-active (err u203))
(define-constant err-invalid-time (err u204))
(define-constant err-no-active-session (err u205))

;; Package manager types
(define-constant PKG-NPM "npm")
(define-constant PKG-YARN "yarn")
(define-constant PKG-PNPM "pnpm")
(define-constant PKG-BUN "bun")
(define-constant PKG-DENO "deno")

;; Shame thresholds (in blocks/hours)
(define-constant MILD-PARALYSIS-THRESHOLD u10)
(define-constant MODERATE-PARALYSIS-THRESHOLD u50)
(define-constant SEVERE-PARALYSIS-THRESHOLD u100)
(define-constant CATASTROPHIC-PARALYSIS-THRESHOLD u200)

;; Productivity scores
(define-constant PRODUCTIVITY-LOSS-MULTIPLIER u10)
(define-constant MAX-REGRET-LEVEL u10)

;; Data Variables
(define-data-var total-sessions uint u0)
(define-data-var total-time-wasted uint u0)
(define-data-var total-developers-paralyzed uint u0)
(define-data-var longest-session-duration uint u0)

;; Data Maps
(define-map developer-paralysis-stats
  { developer: principal }
  {
    total-sessions: uint,
    total-time-spent: uint,
    average-session-duration: uint,
    paralysis-level: uint,
    most-researched-pkg: (string-ascii 10),
    has-active-session: bool,
    productivity-loss: uint
  }
)

(define-map research-sessions
  { developer: principal, session-id: uint }
  {
    package-manager: (string-ascii 10),
    start-time: uint,
    end-time: uint,
    duration: uint,
    comparison-count: uint,
    final-decision: (optional (string-ascii 10)),
    regret-level: uint,
    still-undecided: bool
  }
)

(define-map active-sessions
  { developer: principal }
  {
    session-id: uint,
    package-manager: (string-ascii 10),
    start-time: uint,
    comparison-count: uint
  }
)

(define-map developer-session-counter
  { developer: principal }
  { counter: uint }
)

(define-map package-manager-research-time
  { package-manager: (string-ascii 10) }
  { total-time: uint, research-count: uint }
)

(define-map paralysis-leaderboard
  { rank: uint }
  { developer: principal, wasted-time: uint }
)

(define-map comparison-history
  { developer: principal, comparison-id: uint }
  {
    packages-compared: (list 5 (string-ascii 10)),
    timestamp: uint,
    outcome: (string-ascii 50)
  }
)

;; Private Functions

(define-private (is-valid-package-manager (pkg (string-ascii 10)))
  (or
    (is-eq pkg PKG-NPM)
    (or (is-eq pkg PKG-YARN)
      (or (is-eq pkg PKG-PNPM)
        (or (is-eq pkg PKG-BUN)
          (is-eq pkg PKG-DENO))))
  )
)

(define-private (calculate-paralysis-level (total-time uint))
  (if (>= total-time CATASTROPHIC-PARALYSIS-THRESHOLD)
    u4
    (if (>= total-time SEVERE-PARALYSIS-THRESHOLD)
      u3
      (if (>= total-time MODERATE-PARALYSIS-THRESHOLD)
        u2
        (if (>= total-time MILD-PARALYSIS-THRESHOLD)
          u1
          u0
        )
      )
    )
  )
)

(define-private (calculate-productivity-loss (time-wasted uint))
  (* time-wasted PRODUCTIVITY-LOSS-MULTIPLIER)
)

(define-private (get-next-session-id (developer principal))
  (let
    (
      (current-counter (default-to u0 (get counter (map-get? developer-session-counter { developer: developer }))))
    )
    (begin
      (map-set developer-session-counter
        { developer: developer }
        { counter: (+ current-counter u1) }
      )
      current-counter
    )
  )
)

(define-private (update-package-manager-stats (pkg (string-ascii 10)) (duration uint))
  (let
    (
      (current-stats (map-get? package-manager-research-time { package-manager: pkg }))
    )
    (match current-stats
      stats
      (map-set package-manager-research-time
        { package-manager: pkg }
        {
          total-time: (+ (get total-time stats) duration),
          research-count: (+ (get research-count stats) u1)
        }
      )
      (map-set package-manager-research-time
        { package-manager: pkg }
        { total-time: duration, research-count: u1 }
      )
    )
  )
)

;; Public Functions

(define-public (start-research-session (package-manager (string-ascii 10)))
  (let
    (
      (developer tx-sender)
      (active-session (map-get? active-sessions { developer: developer }))
      (session-id (get-next-session-id developer))
      (current-time stacks-block-height)
    )
    (asserts! (is-valid-package-manager package-manager) err-invalid-package-manager)
    (asserts! (is-none active-session) err-session-already-active)
    
    (map-set active-sessions
      { developer: developer }
      {
        session-id: session-id,
        package-manager: package-manager,
        start-time: current-time,
        comparison-count: u0
      }
    )
    
    (let
      (
        (dev-stats (map-get? developer-paralysis-stats { developer: developer }))
      )
      (match dev-stats
        stats
        (map-set developer-paralysis-stats
          { developer: developer }
          (merge stats { has-active-session: true })
        )
        (begin
          (map-set developer-paralysis-stats
            { developer: developer }
            {
              total-sessions: u0,
              total-time-spent: u0,
              average-session-duration: u0,
              paralysis-level: u0,
              most-researched-pkg: package-manager,
              has-active-session: true,
              productivity-loss: u0
            }
          )
          (var-set total-developers-paralyzed (+ (var-get total-developers-paralyzed) u1))
        )
      )
    )
    
    (ok { session-id: session-id, start-time: current-time })
  )
)

(define-public (end-research-session (final-decision (optional (string-ascii 10))) (regret-level uint) (still-undecided bool))
  (let
    (
      (developer tx-sender)
      (active-session (map-get? active-sessions { developer: developer }))
      (current-time stacks-block-height)
    )
    (asserts! (is-some active-session) err-no-active-session)
    (asserts! (<= regret-level MAX-REGRET-LEVEL) err-invalid-time)
    
    (match active-session
      session
      (let
        (
          (session-id (get session-id session))
          (start-time (get start-time session))
          (duration (- current-time start-time))
          (pkg (get package-manager session))
          (comparison-count (get comparison-count session))
          (dev-stats (unwrap! (map-get? developer-paralysis-stats { developer: developer }) err-session-not-found))
          (new-total-sessions (+ (get total-sessions dev-stats) u1))
          (new-total-time (+ (get total-time-spent dev-stats) duration))
          (new-avg-duration (/ new-total-time new-total-sessions))
        )
        (begin
          ;; Record session details
          (map-set research-sessions
            { developer: developer, session-id: session-id }
            {
              package-manager: pkg,
              start-time: start-time,
              end-time: current-time,
              duration: duration,
              comparison-count: comparison-count,
              final-decision: final-decision,
              regret-level: regret-level,
              still-undecided: still-undecided
            }
          )
          
          ;; Update developer stats
          (map-set developer-paralysis-stats
            { developer: developer }
            {
              total-sessions: new-total-sessions,
              total-time-spent: new-total-time,
              average-session-duration: new-avg-duration,
              paralysis-level: (calculate-paralysis-level new-total-time),
              most-researched-pkg: (get most-researched-pkg dev-stats),
              has-active-session: false,
              productivity-loss: (calculate-productivity-loss new-total-time)
            }
          )
          
          ;; Clear active session
          (map-delete active-sessions { developer: developer })
          
          ;; Update global stats
          (var-set total-sessions (+ (var-get total-sessions) u1))
          (var-set total-time-wasted (+ (var-get total-time-wasted) duration))
          (if (> duration (var-get longest-session-duration))
            (var-set longest-session-duration duration)
            true
          )
          
          ;; Update package manager stats
          (update-package-manager-stats pkg duration)
          
          (ok {
            session-id: session-id,
            duration: duration,
            productivity-lost: (calculate-productivity-loss duration),
            shame-level: (calculate-paralysis-level new-total-time)
          })
        )
      )
      err-no-active-session
    )
  )
)

(define-public (increment-comparison-count)
  (let
    (
      (developer tx-sender)
      (active-session (map-get? active-sessions { developer: developer }))
    )
    (asserts! (is-some active-session) err-no-active-session)
    
    (match active-session
      session
      (begin
        (map-set active-sessions
          { developer: developer }
          (merge session { comparison-count: (+ (get comparison-count session) u1) })
        )
        (ok true)
      )
      err-no-active-session
    )
  )
)

(define-public (abort-session)
  (let
    (
      (developer tx-sender)
    )
    (asserts! (is-some (map-get? active-sessions { developer: developer })) err-no-active-session)
    (map-delete active-sessions { developer: developer })
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-paralysis-stats { developer: developer }))
)

(define-read-only (get-session-details (developer principal) (session-id uint))
  (ok (map-get? research-sessions { developer: developer, session-id: session-id }))
)

(define-read-only (get-active-session (developer principal))
  (ok (map-get? active-sessions { developer: developer }))
)

(define-read-only (get-total-paralysis-time (developer principal))
  (ok (default-to u0 (get total-time-spent (map-get? developer-paralysis-stats { developer: developer }))))
)

(define-read-only (get-paralysis-level (developer principal))
  (ok (default-to u0 (get paralysis-level (map-get? developer-paralysis-stats { developer: developer }))))
)

(define-read-only (get-productivity-loss (developer principal))
  (ok (default-to u0 (get productivity-loss (map-get? developer-paralysis-stats { developer: developer }))))
)

(define-read-only (get-package-manager-stats (pkg (string-ascii 10)))
  (ok (map-get? package-manager-research-time { package-manager: pkg }))
)

(define-read-only (get-global-stats)
  (ok {
    total-sessions: (var-get total-sessions),
    total-time-wasted: (var-get total-time-wasted),
    total-developers: (var-get total-developers-paralyzed),
    longest-session: (var-get longest-session-duration)
  })
)

(define-read-only (check-shame-threshold (developer principal))
  (let
    (
      (paralysis-lvl (default-to u0 (get paralysis-level (map-get? developer-paralysis-stats { developer: developer }))))
    )
    (ok {
      exceeded: (>= paralysis-lvl u2),
      level: paralysis-lvl,
      description: (if (>= paralysis-lvl u4)
        "catastrophic-paralysis"
        (if (>= paralysis-lvl u3)
          "severe-paralysis"
          (if (>= paralysis-lvl u2)
            "moderate-paralysis"
            (if (>= paralysis-lvl u1)
              "mild-paralysis"
              "no-paralysis"
            )
          )
        )
      )
    })
  )
)

(define-read-only (get-session-count (developer principal))
  (ok (default-to u0 (get total-sessions (map-get? developer-paralysis-stats { developer: developer }))))
)

(define-read-only (has-active-session (developer principal))
  (ok (default-to false (get has-active-session (map-get? developer-paralysis-stats { developer: developer }))))
)

(define-read-only (calculate-wasted-potential (developer principal))
  (let
    (
      (time-wasted (default-to u0 (get total-time-spent (map-get? developer-paralysis-stats { developer: developer }))))
    )
    (ok {
      time-wasted: time-wasted,
      productivity-loss: (calculate-productivity-loss time-wasted),
      equivalent-features-not-built: (/ time-wasted u5)
    })
  )
)

(define-read-only (get-shame-level-description (developer principal))
  (let
    (
      (paralysis-lvl (default-to u0 (get paralysis-level (map-get? developer-paralysis-stats { developer: developer }))))
    )
    (ok
      (if (is-eq paralysis-lvl u4)
        "You've spent more time comparing package managers than some people spend on their entire projects"
        (if (is-eq paralysis-lvl u3)
          "Your package manager comparison time is concerning. Maybe just pick one?"
          (if (is-eq paralysis-lvl u2)
            "You're spending a bit too much time on this. They all work fine."
            (if (is-eq paralysis-lvl u1)
              "Slight paralysis detected. Consider making a decision soon."
              "Healthy decision-making. Keep it up!"
            )
          )
        )
      )
    )
  )
)

;; title: npm-vs-yarn-vs-pnpm-decision-paralysis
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

