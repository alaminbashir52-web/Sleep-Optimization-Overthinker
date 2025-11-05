;; Circadian Calibration Console
;; Configures nine bedtime alarms to miss gracefully

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))
(define-constant max-alarms u9)
(define-constant max-snooze-count u10)
(define-constant minutes-per-day u1440)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-alarms-created uint u0)
(define-data-var total-alarms-triggered uint u0)
(define-data-var global-snooze-count uint u0)

;; Data Maps
(define-map user-profiles
  principal
  {
    username: (string-ascii 50),
    total-alarms: uint,
    active-alarms: uint,
    average-sleep-time: uint,
    total-snoozes: uint,
    sleep-score: uint,
    created-at: uint,
    last-updated: uint
  }
)

(define-map alarms
  { owner: principal, alarm-id: uint }
  {
    alarm-name: (string-ascii 100),
    hour: uint,
    minute: uint,
    is-active: bool,
    is-recurring: bool,
    snooze-count: uint,
    snooze-duration: uint,
    times-triggered: uint,
    times-missed: uint,
    created-at: uint,
    last-triggered: uint
  }
)

(define-map sleep-sessions
  { owner: principal, session-id: uint }
  {
    sleep-time: uint,
    wake-time: uint,
    quality-score: uint,
    interruptions: uint,
    total-snoozes: uint,
    notes: (string-ascii 200),
    recorded-at: uint
  }
)

(define-map user-preferences
  principal
  {
    default-snooze-duration: uint,
    max-snooze-allowed: uint,
    gentle-wake-enabled: bool,
    alarm-sound-intensity: uint,
    notification-enabled: bool
  }
)

(define-map sleep-statistics
  principal
  {
    total-sessions: uint,
    total-sleep-time: uint,
    average-quality: uint,
    total-interruptions: uint,
    best-sleep-score: uint,
    worst-sleep-score: uint,
    consistency-score: uint
  }
)

;; Private Functions
(define-private (is-valid-time (hour uint) (minute uint))
  (and (< hour u24) (< minute u60))
)

(define-private (calculate-sleep-score (sleep-duration uint) (interruptions uint) (snoozes uint))
  (let
    (
      (base-score u100)
      (duration-penalty (if (< sleep-duration u360) (- u360 sleep-duration) u0))
      (interruption-penalty (* interruptions u5))
      (snooze-penalty (* snoozes u3))
      (total-penalty (+ duration-penalty (+ interruption-penalty snooze-penalty)))
    )
    (if (> total-penalty base-score)
      u0
      (- base-score total-penalty)
    )
  )
)

(define-private (update-user-statistics (user principal) (session-quality uint))
  (let
    (
      (current-stats (default-to
        {
          total-sessions: u0,
          total-sleep-time: u0,
          average-quality: u0,
          total-interruptions: u0,
          best-sleep-score: u0,
          worst-sleep-score: u100,
          consistency-score: u50
        }
        (map-get? sleep-statistics user)
      ))
    )
    (map-set sleep-statistics user
      (merge current-stats {
        total-sessions: (+ (get total-sessions current-stats) u1),
        average-quality: (/ (+ (* (get average-quality current-stats) (get total-sessions current-stats)) session-quality) (+ (get total-sessions current-stats) u1))
      })
    )
  )
)

;; Public Functions - User Profile Management
(define-public (create-user-profile (username (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? user-profiles caller)) err-already-exists)
    (asserts! (> (len username) u0) err-invalid-input)
    (map-set user-profiles caller {
      username: username,
      total-alarms: u0,
      active-alarms: u0,
      average-sleep-time: u480,
      total-snoozes: u0,
      sleep-score: u50,
      created-at: stacks-block-height,
      last-updated: stacks-block-height
    })
    (map-set user-preferences caller {
      default-snooze-duration: u9,
      max-snooze-allowed: u5,
      gentle-wake-enabled: true,
      alarm-sound-intensity: u5,
      notification-enabled: true
    })
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (update-user-profile (username (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
    )
    (asserts! (> (len username) u0) err-invalid-input)
    (map-set user-profiles caller
      (merge profile {
        username: username,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Public Functions - Alarm Management
(define-public (set-alarm (hour uint) (minute uint) (alarm-name (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
      (alarm-id (get total-alarms profile))
    )
    (asserts! (is-valid-time hour minute) err-invalid-input)
    (asserts! (< (get active-alarms profile) max-alarms) err-invalid-input)
    (asserts! (> (len alarm-name) u0) err-invalid-input)
    (map-set alarms { owner: caller, alarm-id: alarm-id } {
      alarm-name: alarm-name,
      hour: hour,
      minute: minute,
      is-active: true,
      is-recurring: true,
      snooze-count: u0,
      snooze-duration: u9,
      times-triggered: u0,
      times-missed: u0,
      created-at: stacks-block-height,
      last-triggered: u0
    })
    (map-set user-profiles caller
      (merge profile {
        total-alarms: (+ (get total-alarms profile) u1),
        active-alarms: (+ (get active-alarms profile) u1),
        last-updated: stacks-block-height
      })
    )
    (var-set total-alarms-created (+ (var-get total-alarms-created) u1))
    (ok alarm-id)
  )
)

(define-public (update-alarm (alarm-id uint) (hour uint) (minute uint) (alarm-name (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (alarm (unwrap! (map-get? alarms { owner: caller, alarm-id: alarm-id }) err-not-found))
    )
    (asserts! (is-valid-time hour minute) err-invalid-input)
    (asserts! (> (len alarm-name) u0) err-invalid-input)
    (map-set alarms { owner: caller, alarm-id: alarm-id }
      (merge alarm {
        alarm-name: alarm-name,
        hour: hour,
        minute: minute
      })
    )
    (ok true)
  )
)

(define-public (toggle-alarm (alarm-id uint))
  (let
    (
      (caller tx-sender)
      (alarm (unwrap! (map-get? alarms { owner: caller, alarm-id: alarm-id }) err-not-found))
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
      (new-status (not (get is-active alarm)))
    )
    (map-set alarms { owner: caller, alarm-id: alarm-id }
      (merge alarm { is-active: new-status })
    )
    (map-set user-profiles caller
      (merge profile {
        active-alarms: (if new-status
          (+ (get active-alarms profile) u1)
          (- (get active-alarms profile) u1)
        )
      })
    )
    (ok new-status)
  )
)

(define-public (snooze-alarm (alarm-id uint))
  (let
    (
      (caller tx-sender)
      (alarm (unwrap! (map-get? alarms { owner: caller, alarm-id: alarm-id }) err-not-found))
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
      (preferences (unwrap! (map-get? user-preferences caller) err-not-found))
    )
    (asserts! (< (get snooze-count alarm) (get max-snooze-allowed preferences)) err-invalid-input)
    (map-set alarms { owner: caller, alarm-id: alarm-id }
      (merge alarm {
        snooze-count: (+ (get snooze-count alarm) u1),
        last-triggered: stacks-block-height
      })
    )
    (map-set user-profiles caller
      (merge profile {
        total-snoozes: (+ (get total-snoozes profile) u1)
      })
    )
    (var-set global-snooze-count (+ (var-get global-snooze-count) u1))
    (ok true)
  )
)

(define-public (trigger-alarm (alarm-id uint))
  (let
    (
      (caller tx-sender)
      (alarm (unwrap! (map-get? alarms { owner: caller, alarm-id: alarm-id }) err-not-found))
    )
    (asserts! (get is-active alarm) err-invalid-input)
    (map-set alarms { owner: caller, alarm-id: alarm-id }
      (merge alarm {
        times-triggered: (+ (get times-triggered alarm) u1),
        snooze-count: u0,
        last-triggered: stacks-block-height
      })
    )
    (var-set total-alarms-triggered (+ (var-get total-alarms-triggered) u1))
    (ok true)
  )
)

(define-public (record-missed-alarm (alarm-id uint))
  (let
    (
      (caller tx-sender)
      (alarm (unwrap! (map-get? alarms { owner: caller, alarm-id: alarm-id }) err-not-found))
    )
    (map-set alarms { owner: caller, alarm-id: alarm-id }
      (merge alarm {
        times-missed: (+ (get times-missed alarm) u1)
      })
    )
    (ok true)
  )
)

;; Public Functions - Sleep Session Management
(define-public (record-sleep-session (sleep-time uint) (wake-time uint) (interruptions uint) (notes (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
      (stats (unwrap! (map-get? sleep-statistics caller) err-not-found))
      (session-id (get total-sessions stats))
      (sleep-duration (if (> wake-time sleep-time) (- wake-time sleep-time) u0))
      (quality (calculate-sleep-score sleep-duration interruptions (get total-snoozes profile)))
    )
    (asserts! (< sleep-time minutes-per-day) err-invalid-input)
    (asserts! (< wake-time minutes-per-day) err-invalid-input)
    (map-set sleep-sessions { owner: caller, session-id: session-id } {
      sleep-time: sleep-time,
      wake-time: wake-time,
      quality-score: quality,
      interruptions: interruptions,
      total-snoozes: (get total-snoozes profile),
      notes: notes,
      recorded-at: stacks-block-height
    })
    (update-user-statistics caller quality)
    (ok session-id)
  )
)

;; Public Functions - Preferences
(define-public (update-preferences (snooze-duration uint) (max-snooze uint) (gentle-wake bool) (sound-intensity uint))
  (let
    (
      (caller tx-sender)
      (preferences (unwrap! (map-get? user-preferences caller) err-not-found))
    )
    (asserts! (<= snooze-duration u30) err-invalid-input)
    (asserts! (<= max-snooze max-snooze-count) err-invalid-input)
    (asserts! (<= sound-intensity u10) err-invalid-input)
    (map-set user-preferences caller
      (merge preferences {
        default-snooze-duration: snooze-duration,
        max-snooze-allowed: max-snooze,
        gentle-wake-enabled: gentle-wake,
        alarm-sound-intensity: sound-intensity
      })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-alarm (owner principal) (alarm-id uint))
  (ok (map-get? alarms { owner: owner, alarm-id: alarm-id }))
)

(define-read-only (get-sleep-session (owner principal) (session-id uint))
  (ok (map-get? sleep-sessions { owner: owner, session-id: session-id }))
)

(define-read-only (get-user-preferences (user principal))
  (ok (map-get? user-preferences user))
)

(define-read-only (get-sleep-statistics (user principal))
  (ok (map-get? sleep-statistics user))
)

(define-read-only (get-global-stats)
  (ok {
    total-users: (var-get total-users),
    total-alarms-created: (var-get total-alarms-created),
    total-alarms-triggered: (var-get total-alarms-triggered),
    global-snooze-count: (var-get global-snooze-count)
  })
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: circadian-calibration-console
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


