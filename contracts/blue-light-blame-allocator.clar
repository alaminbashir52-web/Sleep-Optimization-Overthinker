;; Blue Light Blame Allocator
;; Distributes accountability across screens and stars

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant max-devices u15)
(define-constant high-blue-light-threshold u750)
(define-constant critical-exposure-minutes u120)
(define-constant safe-distance-cm u50)

;; Data Variables
(define-data-var total-devices-tracked uint u0)
(define-data-var total-exposure-logs uint u0)
(define-data-var total-users uint u0)
(define-data-var global-blue-light-exposure uint u0)

;; Data Maps
(define-map user-tracking-profiles
  principal
  {
    username: (string-ascii 50),
    total-devices: uint,
    total-exposure-time: uint,
    average-blue-light-level: uint,
    blame-score: uint,
    natural-light-exposure: uint,
    artificial-light-exposure: uint,
    created-at: uint,
    last-updated: uint
  }
)

(define-map devices
  { owner: principal, device-id: uint }
  {
    device-name: (string-ascii 100),
    device-type: (string-ascii 50),
    blue-light-intensity: uint,
    average-usage-time: uint,
    total-exposure-sessions: uint,
    is-active: bool,
    has-blue-light-filter: bool,
    distance-from-eyes: uint,
    last-used: uint,
    added-at: uint
  }
)

(define-map exposure-logs
  { owner: principal, log-id: uint }
  {
    device-id: uint,
    exposure-duration: uint,
    blue-light-level: uint,
    time-before-sleep: uint,
    ambient-light-level: uint,
    room-darkness: uint,
    impact-score: uint,
    recorded-at: uint
  }
)

(define-map blame-distribution
  principal
  {
    smartphone-blame: uint,
    computer-blame: uint,
    tablet-blame: uint,
    tv-blame: uint,
    ambient-light-blame: uint,
    natural-light-blame: uint,
    total-blame-points: uint,
    last-calculated: uint
  }
)

(define-map environmental-factors
  { owner: principal, factor-id: uint }
  {
    factor-type: (string-ascii 50),
    factor-name: (string-ascii 100),
    intensity-level: uint,
    duration: uint,
    time-of-day: uint,
    impact-rating: uint,
    recorded-at: uint
  }
)

(define-map daily-reports
  { owner: principal, report-date: uint }
  {
    total-screen-time: uint,
    total-blue-light-exposure: uint,
    peak-exposure-time: uint,
    devices-used: uint,
    primary-culprit-device: uint,
    sleep-disruption-score: uint,
    recommendations-count: uint,
    generated-at: uint
  }
)

(define-map user-settings
  principal
  {
    tracking-enabled: bool,
    alert-threshold: uint,
    bedtime-hour: uint,
    pre-sleep-buffer: uint,
    strict-mode: bool,
    auto-generate-reports: bool
  }
)

;; Private Functions
(define-private (calculate-impact-score (duration uint) (blue-light-level uint) (time-before-sleep uint))
  (let
    (
      (base-impact (* duration blue-light-level))
      (time-multiplier (if (< time-before-sleep u180)
        (if (< time-before-sleep u60) u3 u2)
        u1
      ))
      (intensity-factor (if (> blue-light-level high-blue-light-threshold) u2 u1))
    )
    (/ (* (* base-impact time-multiplier) intensity-factor) u1000)
  )
)

(define-private (calculate-blame-percentage (device-exposure uint) (total-exposure uint))
  (if (is-eq total-exposure u0)
    u0
    (/ (* device-exposure u100) total-exposure)
  )
)

(define-private (determine-risk-level (blue-light-level uint) (duration uint))
  (if (and (> blue-light-level high-blue-light-threshold) (> duration critical-exposure-minutes))
    u3
    (if (or (> blue-light-level high-blue-light-threshold) (> duration critical-exposure-minutes))
      u2
      u1
    )
  )
)

(define-private (update-blame-distribution-internal (user principal) (device-type (string-ascii 50)) (exposure uint))
  (let
    (
      (current-blame (default-to
        {
          smartphone-blame: u0,
          computer-blame: u0,
          tablet-blame: u0,
          tv-blame: u0,
          ambient-light-blame: u0,
          natural-light-blame: u0,
          total-blame-points: u0,
          last-calculated: u0
        }
        (map-get? blame-distribution user)
      ))
    )
    (map-set blame-distribution user
      (merge current-blame {
        smartphone-blame: (if (is-eq device-type "smartphone")
          (+ (get smartphone-blame current-blame) exposure)
          (get smartphone-blame current-blame)
        ),
        computer-blame: (if (is-eq device-type "computer")
          (+ (get computer-blame current-blame) exposure)
          (get computer-blame current-blame)
        ),
        tablet-blame: (if (is-eq device-type "tablet")
          (+ (get tablet-blame current-blame) exposure)
          (get tablet-blame current-blame)
        ),
        tv-blame: (if (is-eq device-type "tv")
          (+ (get tv-blame current-blame) exposure)
          (get tv-blame current-blame)
        ),
        total-blame-points: (+ (get total-blame-points current-blame) exposure),
        last-calculated: stacks-block-height
      })
    )
  )
)

;; Public Functions - User Profile Management
(define-public (create-tracking-profile (username (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? user-tracking-profiles caller)) err-already-exists)
    (asserts! (> (len username) u0) err-invalid-input)
    (map-set user-tracking-profiles caller {
      username: username,
      total-devices: u0,
      total-exposure-time: u0,
      average-blue-light-level: u0,
      blame-score: u0,
      natural-light-exposure: u0,
      artificial-light-exposure: u0,
      created-at: stacks-block-height,
      last-updated: stacks-block-height
    })
    (map-set user-settings caller {
      tracking-enabled: true,
      alert-threshold: u120,
      bedtime-hour: u22,
      pre-sleep-buffer: u60,
      strict-mode: false,
      auto-generate-reports: true
    })
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (update-tracking-profile (username (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-tracking-profiles caller) err-not-found))
    )
    (asserts! (> (len username) u0) err-invalid-input)
    (map-set user-tracking-profiles caller
      (merge profile {
        username: username,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Public Functions - Device Management
(define-public (register-device (device-name (string-ascii 100)) (device-type (string-ascii 50)) (blue-light-intensity uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-tracking-profiles caller) err-not-found))
      (device-id (get total-devices profile))
    )
    (asserts! (< (get total-devices profile) max-devices) err-invalid-input)
    (asserts! (> (len device-name) u0) err-invalid-input)
    (asserts! (> (len device-type) u0) err-invalid-input)
    (asserts! (<= blue-light-intensity u1000) err-invalid-input)
    (map-set devices { owner: caller, device-id: device-id } {
      device-name: device-name,
      device-type: device-type,
      blue-light-intensity: blue-light-intensity,
      average-usage-time: u0,
      total-exposure-sessions: u0,
      is-active: true,
      has-blue-light-filter: false,
      distance-from-eyes: u40,
      last-used: u0,
      added-at: stacks-block-height
    })
    (map-set user-tracking-profiles caller
      (merge profile {
        total-devices: (+ (get total-devices profile) u1),
        last-updated: stacks-block-height
      })
    )
    (var-set total-devices-tracked (+ (var-get total-devices-tracked) u1))
    (ok device-id)
  )
)

(define-public (update-device (device-id uint) (device-name (string-ascii 100)) (blue-light-intensity uint) (has-filter bool))
  (let
    (
      (caller tx-sender)
      (device (unwrap! (map-get? devices { owner: caller, device-id: device-id }) err-not-found))
    )
    (asserts! (> (len device-name) u0) err-invalid-input)
    (asserts! (<= blue-light-intensity u1000) err-invalid-input)
    (map-set devices { owner: caller, device-id: device-id }
      (merge device {
        device-name: device-name,
        blue-light-intensity: blue-light-intensity,
        has-blue-light-filter: has-filter
      })
    )
    (ok true)
  )
)

(define-public (toggle-device (device-id uint))
  (let
    (
      (caller tx-sender)
      (device (unwrap! (map-get? devices { owner: caller, device-id: device-id }) err-not-found))
    )
    (map-set devices { owner: caller, device-id: device-id }
      (merge device { is-active: (not (get is-active device)) })
    )
    (ok (not (get is-active device)))
  )
)

;; Public Functions - Exposure Logging
(define-public (log-device-exposure (device-id uint) (duration uint) (time-before-sleep uint) (ambient-light uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-tracking-profiles caller) err-not-found))
      (device (unwrap! (map-get? devices { owner: caller, device-id: device-id }) err-not-found))
      (log-id (var-get total-exposure-logs))
      (blue-light-level (get blue-light-intensity device))
      (impact (calculate-impact-score duration blue-light-level time-before-sleep))
      (room-darkness (if (< ambient-light u50) u100 (- u100 (/ (* ambient-light u100) u500))))
    )
    (asserts! (> duration u0) err-invalid-input)
    (asserts! (<= ambient-light u500) err-invalid-input)
    (map-set exposure-logs { owner: caller, log-id: log-id } {
      device-id: device-id,
      exposure-duration: duration,
      blue-light-level: blue-light-level,
      time-before-sleep: time-before-sleep,
      ambient-light-level: ambient-light,
      room-darkness: room-darkness,
      impact-score: impact,
      recorded-at: stacks-block-height
    })
    (map-set devices { owner: caller, device-id: device-id }
      (merge device {
        total-exposure-sessions: (+ (get total-exposure-sessions device) u1),
        last-used: stacks-block-height
      })
    )
    (map-set user-tracking-profiles caller
      (merge profile {
        total-exposure-time: (+ (get total-exposure-time profile) duration),
        artificial-light-exposure: (+ (get artificial-light-exposure profile) duration),
        blame-score: (+ (get blame-score profile) impact),
        last-updated: stacks-block-height
      })
    )
    (update-blame-distribution-internal caller (get device-type device) impact)
    (var-set total-exposure-logs (+ (var-get total-exposure-logs) u1))
    (var-set global-blue-light-exposure (+ (var-get global-blue-light-exposure) (* duration blue-light-level)))
    (ok log-id)
  )
)

(define-public (log-environmental-factor (factor-type (string-ascii 50)) (factor-name (string-ascii 100)) (intensity uint) (duration uint) (time-of-day uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-tracking-profiles caller) err-not-found))
      (factor-id (var-get total-exposure-logs))
      (impact (/ (* intensity duration) u100))
    )
    (asserts! (> (len factor-type) u0) err-invalid-input)
    (asserts! (> (len factor-name) u0) err-invalid-input)
    (asserts! (< time-of-day u24) err-invalid-input)
    (map-set environmental-factors { owner: caller, factor-id: factor-id } {
      factor-type: factor-type,
      factor-name: factor-name,
      intensity-level: intensity,
      duration: duration,
      time-of-day: time-of-day,
      impact-rating: impact,
      recorded-at: stacks-block-height
    })
    (map-set user-tracking-profiles caller
      (merge profile {
        natural-light-exposure: (if (is-eq factor-type "natural")
          (+ (get natural-light-exposure profile) duration)
          (get natural-light-exposure profile)
        ),
        last-updated: stacks-block-height
      })
    )
    (ok factor-id)
  )
)

;; Public Functions - Reporting
(define-public (generate-daily-report (report-date uint) (peak-time uint) (primary-device uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-tracking-profiles caller) err-not-found))
      (blame (unwrap! (map-get? blame-distribution caller) err-not-found))
      (disruption-score (get blame-score profile))
    )
    (asserts! (< peak-time u24) err-invalid-input)
    (map-set daily-reports { owner: caller, report-date: report-date } {
      total-screen-time: (get total-exposure-time profile),
      total-blue-light-exposure: (get artificial-light-exposure profile),
      peak-exposure-time: peak-time,
      devices-used: (get total-devices profile),
      primary-culprit-device: primary-device,
      sleep-disruption-score: disruption-score,
      recommendations-count: (determine-risk-level (get average-blue-light-level profile) (get total-exposure-time profile)),
      generated-at: stacks-block-height
    })
    (ok true)
  )
)

;; Public Functions - Settings
(define-public (update-settings (alert-threshold uint) (bedtime-hour uint) (pre-sleep-buffer uint) (strict-mode bool))
  (let
    (
      (caller tx-sender)
      (settings (unwrap! (map-get? user-settings caller) err-not-found))
    )
    (asserts! (< bedtime-hour u24) err-invalid-input)
    (asserts! (<= pre-sleep-buffer u180) err-invalid-input)
    (map-set user-settings caller
      (merge settings {
        alert-threshold: alert-threshold,
        bedtime-hour: bedtime-hour,
        pre-sleep-buffer: pre-sleep-buffer,
        strict-mode: strict-mode
      })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-tracking-profile (user principal))
  (ok (map-get? user-tracking-profiles user))
)

(define-read-only (get-device (owner principal) (device-id uint))
  (ok (map-get? devices { owner: owner, device-id: device-id }))
)

(define-read-only (get-exposure-log (owner principal) (log-id uint))
  (ok (map-get? exposure-logs { owner: owner, log-id: log-id }))
)

(define-read-only (get-blame-distribution (user principal))
  (ok (map-get? blame-distribution user))
)

(define-read-only (get-environmental-factor (owner principal) (factor-id uint))
  (ok (map-get? environmental-factors { owner: owner, factor-id: factor-id }))
)

(define-read-only (get-daily-report (owner principal) (report-date uint))
  (ok (map-get? daily-reports { owner: owner, report-date: report-date }))
)

(define-read-only (get-user-settings (user principal))
  (ok (map-get? user-settings user))
)

(define-read-only (get-global-statistics)
  (ok {
    total-devices-tracked: (var-get total-devices-tracked),
    total-exposure-logs: (var-get total-exposure-logs),
    total-users: (var-get total-users),
    global-blue-light-exposure: (var-get global-blue-light-exposure)
  })
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: blue-light-blame-allocator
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


