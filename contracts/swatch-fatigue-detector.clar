;; Swatch Fatigue Detector Contract
;; Monitors and quantifies decision fatigue during paint swatch comparison sessions

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-SESSION-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SWATCH (err u102))
(define-constant ERR-SESSION-ALREADY-EXISTS (err u103))
(define-constant ERR-COGNITIVE-OVERLOAD (err u104))
(define-constant ERR-INVALID-THRESHOLD (err u105))

;; Cognitive limits and thresholds
(define-constant COGNITIVE-LIMIT u8)
(define-constant FATIGUE-THRESHOLD u75)
(define-constant MAX-SESSION-DURATION u3600) ;; 1 hour in seconds
(define-constant TIME-DECAY-FACTOR u10)

;; Data variables
(define-data-var session-counter uint u0)
(define-data-var global-fatigue-threshold uint u75)

;; Data structures
(define-map sessions
  { user: principal, session-id: uint }
  {
    swatch-count: uint,
    start-time: uint,
    end-time: uint,
    fatigue-score: uint,
    is-active: bool,
    comparison-count: uint
  }
)

(define-map swatches
  { session-id: uint, swatch-id: uint }
  {
    name: (string-ascii 64),
    color-value: uint,
    comparison-count: uint,
    added-at: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-sessions: uint,
    total-swatches-compared: uint,
    average-fatigue-score: uint,
    highest-fatigue-score: uint,
    total-overload-events: uint
  }
)

;; Read-only functions

(define-read-only (get-session (user principal) (session-id uint))
  (map-get? sessions { user: user, session-id: session-id })
)

(define-read-only (get-swatch (session-id uint) (swatch-id uint))
  (map-get? swatches { session-id: session-id, swatch-id: swatch-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-fatigue-threshold)
  (ok (var-get global-fatigue-threshold))
)

(define-read-only (calculate-current-fatigue (user principal) (session-id uint))
  (let
    (
      (session (unwrap! (get-session user session-id) ERR-SESSION-NOT-FOUND))
      (swatch-count (get swatch-count session))
      (comparison-count (get comparison-count session))
      (time-elapsed (- stacks-block-height (get start-time session)))
    )
    (ok (calculate-fatigue-score swatch-count comparison-count time-elapsed))
  )
)

(define-read-only (is-cognitive-overload (user principal) (session-id uint))
  (let
    (
      (session (unwrap! (get-session user session-id) ERR-SESSION-NOT-FOUND))
      (swatch-count (get swatch-count session))
    )
    (ok (>= swatch-count COGNITIVE-LIMIT))
  )
)

;; Private functions

(define-private (calculate-fatigue-score (swatch-count uint) (comparison-count uint) (time-elapsed uint))
  (let
    (
      (swatch-factor (* swatch-count u10))
      (comparison-factor (/ comparison-count u2))
      (time-factor (/ time-elapsed TIME-DECAY-FACTOR))
      (raw-score (+ (+ swatch-factor comparison-factor) time-factor))
    )
    (if (> raw-score u100)
      u100
      raw-score
    )
  )
)

(define-private (increment-session-counter)
  (let
    (
      (current (var-get session-counter))
    )
    (var-set session-counter (+ current u1))
    current
  )
)

;; Public functions

(define-public (start-session)
  (let
    (
      (user tx-sender)
      (session-id (increment-session-counter))
      (existing-session (get-session user session-id))
    )
    (asserts! (is-none existing-session) ERR-SESSION-ALREADY-EXISTS)
    (map-set sessions
      { user: user, session-id: session-id }
      {
        swatch-count: u0,
        start-time: stacks-block-height,
        end-time: u0,
        fatigue-score: u0,
        is-active: true,
        comparison-count: u0
      }
    )
    (ok session-id)
  )
)

(define-public (add-swatch (session-id uint) (name (string-ascii 64)) (color-value uint))
  (let
    (
      (user tx-sender)
      (session (unwrap! (get-session user session-id) ERR-SESSION-NOT-FOUND))
      (current-swatch-count (get swatch-count session))
      (new-swatch-id (+ current-swatch-count u1))
    )
    (asserts! (get is-active session) ERR-NOT-AUTHORIZED)
    (asserts! (< color-value u16777216) ERR-INVALID-SWATCH) ;; Max RGB value
    
    ;; Add swatch
    (map-set swatches
      { session-id: session-id, swatch-id: new-swatch-id }
      {
        name: name,
        color-value: color-value,
        comparison-count: u0,
        added-at: stacks-block-height
      }
    )
    
    ;; Update session
    (map-set sessions
      { user: user, session-id: session-id }
      (merge session { swatch-count: new-swatch-id })
    )
    
    (ok new-swatch-id)
  )
)

(define-public (record-comparison (session-id uint) (swatch-id-1 uint) (swatch-id-2 uint))
  (let
    (
      (user tx-sender)
      (session (unwrap! (get-session user session-id) ERR-SESSION-NOT-FOUND))
      (current-comparisons (get comparison-count session))
    )
    (asserts! (get is-active session) ERR-NOT-AUTHORIZED)
    
    ;; Update session comparison count
    (map-set sessions
      { user: user, session-id: session-id }
      (merge session { comparison-count: (+ current-comparisons u1) })
    )
    
    (ok true)
  )
)

(define-public (end-session (session-id uint))
  (let
    (
      (user tx-sender)
      (session (unwrap! (get-session user session-id) ERR-SESSION-NOT-FOUND))
      (swatch-count (get swatch-count session))
      (comparison-count (get comparison-count session))
      (time-elapsed (- stacks-block-height (get start-time session)))
      (final-fatigue-score (calculate-fatigue-score swatch-count comparison-count time-elapsed))
    )
    (asserts! (get is-active session) ERR-NOT-AUTHORIZED)
    
    ;; Update session
    (map-set sessions
      { user: user, session-id: session-id }
      (merge session 
        {
          is-active: false,
          end-time: stacks-block-height,
          fatigue-score: final-fatigue-score
        }
      )
    )
    
    ;; Update user stats
    (update-user-stats user final-fatigue-score swatch-count (>= swatch-count COGNITIVE-LIMIT))
    
    (ok final-fatigue-score)
  )
)

(define-public (update-fatigue-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-threshold u100) ERR-INVALID-THRESHOLD)
    (var-set global-fatigue-threshold new-threshold)
    (ok true)
  )
)

;; Private helper for updating user stats
(define-private (update-user-stats (user principal) (session-fatigue uint) (swatch-count uint) (was-overload bool))
  (let
    (
      (current-stats (default-to
        {
          total-sessions: u0,
          total-swatches-compared: u0,
          average-fatigue-score: u0,
          highest-fatigue-score: u0,
          total-overload-events: u0
        }
        (get-user-stats user)
      ))
      (new-session-count (+ (get total-sessions current-stats) u1))
      (new-swatch-total (+ (get total-swatches-compared current-stats) swatch-count))
      (new-average (/ (+ (* (get average-fatigue-score current-stats) (get total-sessions current-stats)) session-fatigue) new-session-count))
      (new-highest (if (> session-fatigue (get highest-fatigue-score current-stats)) session-fatigue (get highest-fatigue-score current-stats)))
      (new-overload-count (if was-overload (+ (get total-overload-events current-stats) u1) (get total-overload-events current-stats)))
    )
    (map-set user-stats
      { user: user }
      {
        total-sessions: new-session-count,
        total-swatches-compared: new-swatch-total,
        average-fatigue-score: new-average,
        highest-fatigue-score: new-highest,
        total-overload-events: new-overload-count
      }
    )
  )
)

;; title: swatch-fatigue-detector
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

