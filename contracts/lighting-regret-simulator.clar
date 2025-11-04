;; Lighting Regret Simulator Contract
;; Predicts paint color appearance under various lighting conditions and calculates regret probability

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-COLOR-NOT-FOUND (err u201))
(define-constant ERR-INVALID-COLOR (err u202))
(define-constant ERR-SCENARIO-NOT-FOUND (err u203))
(define-constant ERR-INVALID-SCENARIO (err u204))
(define-constant ERR-DUPLICATE-COLOR (err u205))

;; Lighting scenario constants
(define-constant SCENARIO-NATURAL-NORTH u1)
(define-constant SCENARIO-NATURAL-SOUTH u2)
(define-constant SCENARIO-NATURAL-EAST u3)
(define-constant SCENARIO-NATURAL-WEST u4)
(define-constant SCENARIO-LED-COOL u5)
(define-constant SCENARIO-LED-WARM u6)
(define-constant SCENARIO-INCANDESCENT u7)
(define-constant SCENARIO-SUNSET u8)
(define-constant SCENARIO-OVERCAST u9)
(define-constant SCENARIO-FLUORESCENT u10)

;; Regret thresholds
(define-constant LOW-REGRET-THRESHOLD u30)
(define-constant MEDIUM-REGRET-THRESHOLD u60)
(define-constant HIGH-REGRET-THRESHOLD u80)

;; Data variables
(define-data-var color-counter uint u0)
(define-data-var prediction-counter uint u0)

;; Data structures
(define-map paint-colors
  { color-id: uint }
  {
    name: (string-ascii 64),
    base-color-value: uint,
    owner: principal,
    registered-at: uint,
    prediction-count: uint
  }
)

(define-map lighting-scenarios
  { scenario-id: uint }
  {
    name: (string-ascii 32),
    temperature: uint,  ;; Kelvin value
    intensity-modifier: uint,  ;; Percentage 0-100
    color-shift-red: int,  ;; RGB shift values
    color-shift-green: int,
    color-shift-blue: int
  }
)

(define-map regret-predictions
  { prediction-id: uint }
  {
    color-id: uint,
    scenario-id: uint,
    predicted-color: uint,
    regret-score: uint,
    confidence-level: uint,
    user: principal,
    predicted-at: uint
  }
)

(define-map color-outcomes
  { color-id: uint, scenario-id: uint }
  {
    actual-regret-count: uint,
    satisfaction-count: uint,
    average-actual-regret: uint,
    total-feedback: uint
  }
)

(define-map user-predictions
  { user: principal }
  {
    total-predictions: uint,
    average-regret-score: uint,
    colors-registered: uint,
    high-risk-predictions: uint
  }
)

;; Initialize lighting scenarios
(map-set lighting-scenarios { scenario-id: SCENARIO-NATURAL-NORTH }
  { name: "Natural-North", temperature: u6500, intensity-modifier: u80, 
    color-shift-red: 0, color-shift-green: 5, color-shift-blue: 10 })

(map-set lighting-scenarios { scenario-id: SCENARIO-NATURAL-SOUTH }
  { name: "Natural-South", temperature: u5500, intensity-modifier: u100, 
    color-shift-red: 10, color-shift-green: 5, color-shift-blue: 0 })

(map-set lighting-scenarios { scenario-id: SCENARIO-LED-COOL }
  { name: "LED-Cool", temperature: u5000, intensity-modifier: u90, 
    color-shift-red: -5, color-shift-green: 0, color-shift-blue: 15 })

(map-set lighting-scenarios { scenario-id: SCENARIO-LED-WARM }
  { name: "LED-Warm", temperature: u2700, intensity-modifier: u85, 
    color-shift-red: 20, color-shift-green: 10, color-shift-blue: -10 })

(map-set lighting-scenarios { scenario-id: SCENARIO-INCANDESCENT }
  { name: "Incandescent", temperature: u2400, intensity-modifier: u75, 
    color-shift-red: 25, color-shift-green: 15, color-shift-blue: -15 })

(map-set lighting-scenarios { scenario-id: SCENARIO-SUNSET }
  { name: "Sunset", temperature: u2000, intensity-modifier: u60, 
    color-shift-red: 40, color-shift-green: 20, color-shift-blue: -20 })

;; Read-only functions

(define-read-only (get-color (color-id uint))
  (map-get? paint-colors { color-id: color-id })
)

(define-read-only (get-scenario (scenario-id uint))
  (map-get? lighting-scenarios { scenario-id: scenario-id })
)

(define-read-only (get-prediction (prediction-id uint))
  (map-get? regret-predictions { prediction-id: prediction-id })
)

(define-read-only (get-color-outcome (color-id uint) (scenario-id uint))
  (map-get? color-outcomes { color-id: color-id, scenario-id: scenario-id })
)

(define-read-only (get-user-prediction-stats (user principal))
  (map-get? user-predictions { user: user })
)

(define-read-only (get-regret-risk-level (regret-score uint))
  (if (< regret-score LOW-REGRET-THRESHOLD)
    (ok "low")
    (if (< regret-score MEDIUM-REGRET-THRESHOLD)
      (ok "medium")
      (if (< regret-score HIGH-REGRET-THRESHOLD)
        (ok "high")
        (ok "critical")
      )
    )
  )
)

;; Private functions

(define-private (increment-color-counter)
  (let ((current (var-get color-counter)))
    (var-set color-counter (+ current u1))
    current
  )
)

(define-private (increment-prediction-counter)
  (let ((current (var-get prediction-counter)))
    (var-set prediction-counter (+ current u1))
    current
  )
)

(define-private (extract-rgb-components (color-value uint))
  {
    red: (/ (mod color-value u16777216) u65536),
    green: (/ (mod color-value u65536) u256),
    blue: (mod color-value u256)
  }
)

(define-private (apply-color-shift (component uint) (shift int))
  (let
    (
      (shifted (if (>= shift 0)
        (+ component (to-uint shift))
        (if (>= component (to-uint (- 0 shift)))
          (- component (to-uint (- 0 shift)))
          u0
        )
      ))
    )
    (if (> shifted u255) u255 shifted)
  )
)

(define-private (calculate-color-shift (base-color uint) (scenario-id uint))
  (let
    (
      (scenario (unwrap-panic (get-scenario scenario-id)))
      (rgb (extract-rgb-components base-color))
      (new-red (apply-color-shift (get red rgb) (get color-shift-red scenario)))
      (new-green (apply-color-shift (get green rgb) (get color-shift-green scenario)))
      (new-blue (apply-color-shift (get blue rgb) (get color-shift-blue scenario)))
    )
    (+ (+ (* new-red u65536) (* new-green u256)) new-blue)
  )
)

(define-private (calculate-regret-score (base-color uint) (predicted-color uint) (scenario-id uint))
  (let
    (
      (base-rgb (extract-rgb-components base-color))
      (predicted-rgb (extract-rgb-components predicted-color))
      (red-diff (if (> (get red base-rgb) (get red predicted-rgb))
        (- (get red base-rgb) (get red predicted-rgb))
        (- (get red predicted-rgb) (get red base-rgb))
      ))
      (green-diff (if (> (get green base-rgb) (get green predicted-rgb))
        (- (get green base-rgb) (get green predicted-rgb))
        (- (get green predicted-rgb) (get green base-rgb))
      ))
      (blue-diff (if (> (get blue base-rgb) (get blue predicted-rgb))
        (- (get blue base-rgb) (get blue predicted-rgb))
        (- (get blue predicted-rgb) (get blue base-rgb))
      ))
      (total-diff (+ (+ red-diff green-diff) blue-diff))
      (regret-score (/ (* total-diff u100) u765))  ;; Max possible diff is 765 (255*3)
    )
    regret-score
  )
)

;; Public functions

(define-public (register-color (name (string-ascii 64)) (color-value uint))
  (let
    (
      (color-id (increment-color-counter))
      (user tx-sender)
    )
    (asserts! (< color-value u16777216) ERR-INVALID-COLOR)
    
    (map-set paint-colors
      { color-id: color-id }
      {
        name: name,
        base-color-value: color-value,
        owner: user,
        registered-at: stacks-block-height,
        prediction-count: u0
      }
    )
    
    ;; Update user stats
    (update-user-registration user)
    
    (ok color-id)
  )
)

(define-public (predict-regret (color-id uint) (scenario-id uint))
  (let
    (
      (user tx-sender)
      (color (unwrap! (get-color color-id) ERR-COLOR-NOT-FOUND))
      (scenario (unwrap! (get-scenario scenario-id) ERR-SCENARIO-NOT-FOUND))
      (base-color (get base-color-value color))
      (predicted-color (calculate-color-shift base-color scenario-id))
      (regret-score (calculate-regret-score base-color predicted-color scenario-id))
      (prediction-id (increment-prediction-counter))
      (confidence (calculate-confidence scenario-id))
    )
    ;; Store prediction
    (map-set regret-predictions
      { prediction-id: prediction-id }
      {
        color-id: color-id,
        scenario-id: scenario-id,
        predicted-color: predicted-color,
        regret-score: regret-score,
        confidence-level: confidence,
        user: user,
        predicted-at: stacks-block-height
      }
    )
    
    ;; Update color prediction count
    (map-set paint-colors
      { color-id: color-id }
      (merge color { prediction-count: (+ (get prediction-count color) u1) })
    )
    
    ;; Update user prediction stats
    (update-user-prediction-stats user regret-score)
    
    (ok { prediction-id: prediction-id, regret-score: regret-score, confidence: confidence })
  )
)

(define-public (record-actual-outcome (color-id uint) (scenario-id uint) (was-regretted bool))
  (let
    (
      (user tx-sender)
      (color (unwrap! (get-color color-id) ERR-COLOR-NOT-FOUND))
      (current-outcome (default-to
        { actual-regret-count: u0, satisfaction-count: u0, average-actual-regret: u0, total-feedback: u0 }
        (get-color-outcome color-id scenario-id)
      ))
      (new-regret-count (if was-regretted (+ (get actual-regret-count current-outcome) u1) (get actual-regret-count current-outcome)))
      (new-satisfaction-count (if was-regretted (get satisfaction-count current-outcome) (+ (get satisfaction-count current-outcome) u1)))
      (new-total-feedback (+ (get total-feedback current-outcome) u1))
      (new-average (/ (* new-regret-count u100) new-total-feedback))
    )
    (asserts! (is-eq user (get owner color)) ERR-NOT-AUTHORIZED)
    
    (map-set color-outcomes
      { color-id: color-id, scenario-id: scenario-id }
      {
        actual-regret-count: new-regret-count,
        satisfaction-count: new-satisfaction-count,
        average-actual-regret: new-average,
        total-feedback: new-total-feedback
      }
    )
    
    (ok true)
  )
)

(define-public (add-custom-scenario (name (string-ascii 32)) (temperature uint) (intensity uint) 
  (shift-red int) (shift-green int) (shift-blue int))
  (let
    (
      (scenario-id (+ SCENARIO-FLUORESCENT u1))  ;; Custom scenarios start after predefined ones
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= intensity u100) ERR-INVALID-SCENARIO)
    
    (map-set lighting-scenarios
      { scenario-id: scenario-id }
      {
        name: name,
        temperature: temperature,
        intensity-modifier: intensity,
        color-shift-red: shift-red,
        color-shift-green: shift-green,
        color-shift-blue: shift-blue
      }
    )
    
    (ok scenario-id)
  )
)

;; Private helper functions

(define-private (calculate-confidence (scenario-id uint))
  ;; Base confidence on scenario type; well-studied scenarios have higher confidence
  (if (<= scenario-id u6)
    u85  ;; Natural and LED scenarios are well-studied
    u70  ;; Other scenarios have lower confidence
  )
)

(define-private (update-user-registration (user principal))
  (let
    (
      (current-stats (default-to
        { total-predictions: u0, average-regret-score: u0, colors-registered: u0, high-risk-predictions: u0 }
        (get-user-prediction-stats user)
      ))
    )
    (map-set user-predictions
      { user: user }
      (merge current-stats { colors-registered: (+ (get colors-registered current-stats) u1) })
    )
  )
)

(define-private (update-user-prediction-stats (user principal) (regret-score uint))
  (let
    (
      (current-stats (default-to
        { total-predictions: u0, average-regret-score: u0, colors-registered: u0, high-risk-predictions: u0 }
        (get-user-prediction-stats user)
      ))
      (new-prediction-count (+ (get total-predictions current-stats) u1))
      (new-average (/ (+ (* (get average-regret-score current-stats) (get total-predictions current-stats)) regret-score) new-prediction-count))
      (is-high-risk (>= regret-score HIGH-REGRET-THRESHOLD))
      (new-high-risk-count (if is-high-risk (+ (get high-risk-predictions current-stats) u1) (get high-risk-predictions current-stats)))
    )
    (map-set user-predictions
      { user: user }
      {
        total-predictions: new-prediction-count,
        average-regret-score: new-average,
        colors-registered: (get colors-registered current-stats),
        high-risk-predictions: new-high-risk-count
      }
    )
  )
)

;; title: lighting-regret-simulator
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

