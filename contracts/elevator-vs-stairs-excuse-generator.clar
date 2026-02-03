;; title: elevator-vs-stairs-excuse-generator
;; version: 1.0.0
;; summary: Logs reasons why 'just this once' became a lifestyle
;; description: Tracks and immortalizes excuses for choosing the elevator over stairs,
;;              creating an immutable record of fitness avoidance patterns.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-excuse (err u101))
(define-constant err-excuse-not-found (err u102))
(define-constant err-invalid-floor-count (err u103))
(define-constant err-user-not-found (err u104))
(define-constant max-excuse-length u500)
(define-constant max-floor-count u200)

;; Data Variables
(define-data-var total-excuses uint u0)
(define-data-var total-users uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; Map to store individual excuses with full details
(define-map excuses
  { excuse-id: uint }
  {
    user: principal,
    excuse-text: (string-ascii 500),
    floor-count: uint,
    timestamp: uint,
    block-height: uint
  }
)

;; Map to track user-specific excuse counts and statistics
(define-map user-stats
  { user: principal }
  {
    total-excuses: uint,
    total-floors-avoided: uint,
    first-excuse-id: uint,
    last-excuse-id: uint,
    most-common-floor-count: uint
  }
)

;; Map to track excuse frequency by text (for pattern analysis)
(define-map excuse-frequency
  { excuse-hash: (buff 32) }
  {
    count: uint,
    first-used-by: principal,
    last-used-at: uint
  }
)

;; Map to link users to their excuse IDs (for pagination)
(define-map user-excuse-list
  { user: principal, index: uint }
  { excuse-id: uint }
)

;; Map to track daily excuse counts per user
(define-map daily-excuse-count
  { user: principal, day: uint }
  { count: uint }
)

;; Public Functions

;; Log a new excuse for choosing the elevator
(define-public (log-excuse (excuse (string-ascii 500)) (floors uint))
  (let
    (
      (excuse-id (var-get total-excuses))
      (sender tx-sender)
      (excuse-hash (sha256 (unwrap-panic (to-consensus-buff? excuse))))
      (current-day (/ stacks-block-height u144)) ;; Approximate day (assuming ~10 min blocks)
    )
    ;; Validate inputs
    (asserts! (var-get contract-active) (err u105))
    (asserts! (> (len excuse) u0) err-invalid-excuse)
    (asserts! (<= (len excuse) max-excuse-length) err-invalid-excuse)
    (asserts! (> floors u0) err-invalid-floor-count)
    (asserts! (<= floors max-floor-count) err-invalid-floor-count)
    
    ;; Store the excuse
    (map-set excuses
      { excuse-id: excuse-id }
      {
        user: sender,
        excuse-text: excuse,
        floor-count: floors,
        timestamp: stacks-block-height,
        block-height: stacks-block-height
      }
    )
    
    ;; Update user statistics
    (match (map-get? user-stats { user: sender })
      user-data
        (map-set user-stats
          { user: sender }
          {
            total-excuses: (+ (get total-excuses user-data) u1),
            total-floors-avoided: (+ (get total-floors-avoided user-data) floors),
            first-excuse-id: (get first-excuse-id user-data),
            last-excuse-id: excuse-id,
            most-common-floor-count: (if (> floors (get most-common-floor-count user-data))
              floors
              (get most-common-floor-count user-data))
          }
        )
      ;; First excuse for this user
      (begin
        (map-set user-stats
          { user: sender }
          {
            total-excuses: u1,
            total-floors-avoided: floors,
            first-excuse-id: excuse-id,
            last-excuse-id: excuse-id,
            most-common-floor-count: floors
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
      )
    )
    
    ;; Update excuse frequency tracking
    (match (map-get? excuse-frequency { excuse-hash: excuse-hash })
      freq-data
        (map-set excuse-frequency
          { excuse-hash: excuse-hash }
          {
            count: (+ (get count freq-data) u1),
            first-used-by: (get first-used-by freq-data),
            last-used-at: stacks-block-height
          }
        )
      ;; First time this excuse is used
      (map-set excuse-frequency
        { excuse-hash: excuse-hash }
        {
          count: u1,
          first-used-by: sender,
          last-used-at: stacks-block-height
        }
      )
    )
    
    ;; Add to user's excuse list
    (let
      ((user-excuse-count (default-to u0 (get total-excuses (map-get? user-stats { user: sender })))))
      (map-set user-excuse-list
        { user: sender, index: (- user-excuse-count u1) }
        { excuse-id: excuse-id }
      )
    )
    
    ;; Update daily count
    (match (map-get? daily-excuse-count { user: sender, day: current-day })
      daily-data
        (map-set daily-excuse-count
          { user: sender, day: current-day }
          { count: (+ (get count daily-data) u1) }
        )
      (map-set daily-excuse-count
        { user: sender, day: current-day }
        { count: u1 }
      )
    )
    
    ;; Increment total excuses counter
    (var-set total-excuses (+ excuse-id u1))
    
    (ok excuse-id)
  )
)

;; Toggle contract active state (owner only)
(define-public (toggle-contract-state)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

;; Read-Only Functions

;; Get excuse details by ID
(define-read-only (get-excuse (excuse-id uint))
  (ok (map-get? excuses { excuse-id: excuse-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get total excuses logged in the system
(define-read-only (get-total-excuses)
  (ok (var-get total-excuses))
)

;; Get total number of unique users
(define-read-only (get-total-users)
  (ok (var-get total-users))
)

;; Get excuse frequency data
(define-read-only (get-excuse-frequency (excuse (string-ascii 500)))
  (let
    ((excuse-hash (sha256 (unwrap-panic (to-consensus-buff? excuse)))))
    (ok (map-get? excuse-frequency { excuse-hash: excuse-hash }))
  )
)

;; Get user's excuse at specific index
(define-read-only (get-user-excuse-at-index (user principal) (index uint))
  (match (map-get? user-excuse-list { user: user, index: index })
    excuse-data (ok (some (get excuse-id excuse-data)))
    (ok none)
  )
)

;; Get daily excuse count for a user
(define-read-only (get-daily-excuse-count (user principal) (day uint))
  (ok (map-get? daily-excuse-count { user: user, day: day }))
)

;; Calculate guilt score for a user (floors avoided per excuse)
(define-read-only (calculate-guilt-score (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (if (> (get total-excuses stats) u0)
        (ok (/ (get total-floors-avoided stats) (get total-excuses stats)))
        (ok u0)
      )
    err-user-not-found
  )
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get the current day number (for daily tracking)
(define-read-only (get-current-day)
  (ok (/ stacks-block-height u144))
)

