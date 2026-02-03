;; title: workout-clothes-purchase-to-actual-gym-ratio
;; version: 1.0.0
;; summary: Tracks athletic wear as percentage of closet vs. gym visits
;; description: Monitors the ratio between workout clothing purchases and actual gym attendance,
;;              creating a guilt-inducing metric of fitness intentions versus reality.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-amount (err u201))
(define-constant err-invalid-description (err u202))
(define-constant err-user-not-found (err u203))
(define-constant err-purchase-not-found (err u204))
(define-constant err-visit-not-found (err u205))
(define-constant err-invalid-percentage (err u206))
(define-constant max-description-length u300)
(define-constant max-closet-percentage u100)
(define-constant microstacks-per-stx u1000000)

;; Data Variables
(define-data-var total-purchases uint u0)
(define-data-var total-gym-visits uint u0)
(define-data-var total-users uint u0)
(define-data-var total-spent-microstx uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; Map to store individual purchase records
(define-map purchases
  { purchase-id: uint }
  {
    user: principal,
    amount-microstx: uint,
    description: (string-ascii 300),
    closet-percentage: uint,
    timestamp: uint,
    block-height: uint
  }
)

;; Map to store individual gym visit records
(define-map gym-visits
  { visit-id: uint }
  {
    user: principal,
    activity: (string-ascii 300),
    duration-minutes: uint,
    timestamp: uint,
    block-height: uint
  }
)

;; Map to track user statistics
(define-map user-stats
  { user: principal }
  {
    total-purchases: uint,
    total-gym-visits: uint,
    total-spent-microstx: uint,
    current-closet-percentage: uint,
    first-purchase-id: uint,
    last-purchase-id: uint,
    first-visit-id: uint,
    last-visit-id: uint,
    total-workout-minutes: uint
  }
)

;; Map to link users to their purchase IDs
(define-map user-purchase-list
  { user: principal, index: uint }
  { purchase-id: uint }
)

;; Map to link users to their gym visit IDs
(define-map user-visit-list
  { user: principal, index: uint }
  { visit-id: uint }
)

;; Map to track monthly statistics per user
(define-map monthly-stats
  { user: principal, month: uint }
  {
    purchases: uint,
    visits: uint,
    spent-microstx: uint
  }
)

;; Map to track streak data
(define-map user-streaks
  { user: principal }
  {
    current-visit-streak: uint,
    longest-visit-streak: uint,
    last-visit-day: uint,
    current-purchase-streak: uint,
    last-purchase-day: uint
  }
)

;; Public Functions

;; Record a workout clothing purchase
(define-public (record-purchase (amount-microstx uint) (description (string-ascii 300)) (closet-percentage uint))
  (let
    (
      (purchase-id (var-get total-purchases))
      (sender tx-sender)
      (current-month (/ stacks-block-height u4320)) ;; Approximate month (30 days * 144 blocks)
      (current-day (/ stacks-block-height u144))
    )
    ;; Validate inputs
    (asserts! (var-get contract-active) (err u207))
    (asserts! (> amount-microstx u0) err-invalid-amount)
    (asserts! (> (len description) u0) err-invalid-description)
    (asserts! (<= (len description) max-description-length) err-invalid-description)
    (asserts! (<= closet-percentage max-closet-percentage) err-invalid-percentage)
    
    ;; Store the purchase
    (map-set purchases
      { purchase-id: purchase-id }
      {
        user: sender,
        amount-microstx: amount-microstx,
        description: description,
        closet-percentage: closet-percentage,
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
            total-purchases: (+ (get total-purchases user-data) u1),
            total-gym-visits: (get total-gym-visits user-data),
            total-spent-microstx: (+ (get total-spent-microstx user-data) amount-microstx),
            current-closet-percentage: closet-percentage,
            first-purchase-id: (get first-purchase-id user-data),
            last-purchase-id: purchase-id,
            first-visit-id: (get first-visit-id user-data),
            last-visit-id: (get last-visit-id user-data),
            total-workout-minutes: (get total-workout-minutes user-data)
          }
        )
      ;; First purchase for this user
      (begin
        (map-set user-stats
          { user: sender }
          {
            total-purchases: u1,
            total-gym-visits: u0,
            total-spent-microstx: amount-microstx,
            current-closet-percentage: closet-percentage,
            first-purchase-id: purchase-id,
            last-purchase-id: purchase-id,
            first-visit-id: u0,
            last-visit-id: u0,
            total-workout-minutes: u0
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
      )
    )
    
    ;; Add to user's purchase list
    (let
      ((user-purchase-count (default-to u0 (get total-purchases (map-get? user-stats { user: sender })))))
      (map-set user-purchase-list
        { user: sender, index: (- user-purchase-count u1) }
        { purchase-id: purchase-id }
      )
    )
    
    ;; Update monthly statistics
    (match (map-get? monthly-stats { user: sender, month: current-month })
      month-data
        (map-set monthly-stats
          { user: sender, month: current-month }
          {
            purchases: (+ (get purchases month-data) u1),
            visits: (get visits month-data),
            spent-microstx: (+ (get spent-microstx month-data) amount-microstx)
          }
        )
      (map-set monthly-stats
        { user: sender, month: current-month }
        {
          purchases: u1,
          visits: u0,
          spent-microstx: amount-microstx
        }
      )
    )
    
    ;; Update purchase streak
    (match (map-get? user-streaks { user: sender })
      streak-data
        (let
          ((days-since-last (- current-day (get last-purchase-day streak-data))))
          (map-set user-streaks
            { user: sender }
            (merge streak-data {
              current-purchase-streak: (if (<= days-since-last u1)
                (+ (get current-purchase-streak streak-data) u1)
                u1),
              last-purchase-day: current-day
            })
          )
        )
      (map-set user-streaks
        { user: sender }
        {
          current-visit-streak: u0,
          longest-visit-streak: u0,
          last-visit-day: u0,
          current-purchase-streak: u1,
          last-purchase-day: current-day
        }
      )
    )
    
    ;; Increment global counters
    (var-set total-purchases (+ purchase-id u1))
    (var-set total-spent-microstx (+ (var-get total-spent-microstx) amount-microstx))
    
    (ok purchase-id)
  )
)

;; Log a gym visit
(define-public (log-gym-visit (activity (string-ascii 300)) (duration-minutes uint))
  (let
    (
      (visit-id (var-get total-gym-visits))
      (sender tx-sender)
      (current-month (/ stacks-block-height u4320))
      (current-day (/ stacks-block-height u144))
    )
    ;; Validate inputs
    (asserts! (var-get contract-active) (err u207))
    (asserts! (> (len activity) u0) err-invalid-description)
    (asserts! (<= (len activity) max-description-length) err-invalid-description)
    (asserts! (> duration-minutes u0) err-invalid-amount)
    
    ;; Store the gym visit
    (map-set gym-visits
      { visit-id: visit-id }
      {
        user: sender,
        activity: activity,
        duration-minutes: duration-minutes,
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
            total-purchases: (get total-purchases user-data),
            total-gym-visits: (+ (get total-gym-visits user-data) u1),
            total-spent-microstx: (get total-spent-microstx user-data),
            current-closet-percentage: (get current-closet-percentage user-data),
            first-purchase-id: (get first-purchase-id user-data),
            last-purchase-id: (get last-purchase-id user-data),
            first-visit-id: (if (is-eq (get total-gym-visits user-data) u0)
              visit-id
              (get first-visit-id user-data)),
            last-visit-id: visit-id,
            total-workout-minutes: (+ (get total-workout-minutes user-data) duration-minutes)
          }
        )
      ;; First visit for this user (but might have purchases)
      (begin
        (map-set user-stats
          { user: sender }
          {
            total-purchases: u0,
            total-gym-visits: u1,
            total-spent-microstx: u0,
            current-closet-percentage: u0,
            first-purchase-id: u0,
            last-purchase-id: u0,
            first-visit-id: visit-id,
            last-visit-id: visit-id,
            total-workout-minutes: duration-minutes
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
      )
    )
    
    ;; Add to user's visit list
    (let
      ((user-visit-count (default-to u0 (get total-gym-visits (map-get? user-stats { user: sender })))))
      (map-set user-visit-list
        { user: sender, index: (- user-visit-count u1) }
        { visit-id: visit-id }
      )
    )
    
    ;; Update monthly statistics
    (match (map-get? monthly-stats { user: sender, month: current-month })
      month-data
        (map-set monthly-stats
          { user: sender, month: current-month }
          {
            purchases: (get purchases month-data),
            visits: (+ (get visits month-data) u1),
            spent-microstx: (get spent-microstx month-data)
          }
        )
      (map-set monthly-stats
        { user: sender, month: current-month }
        {
          purchases: u0,
          visits: u1,
          spent-microstx: u0
        }
      )
    )
    
    ;; Update visit streak
    (match (map-get? user-streaks { user: sender })
      streak-data
        (let
          (
            (days-since-last (- current-day (get last-visit-day streak-data)))
            (new-streak (if (<= days-since-last u1)
              (+ (get current-visit-streak streak-data) u1)
              u1))
          )
          (map-set user-streaks
            { user: sender }
            (merge streak-data {
              current-visit-streak: new-streak,
              longest-visit-streak: (if (> new-streak (get longest-visit-streak streak-data))
                new-streak
                (get longest-visit-streak streak-data)),
              last-visit-day: current-day
            })
          )
        )
      (map-set user-streaks
        { user: sender }
        {
          current-visit-streak: u1,
          longest-visit-streak: u1,
          last-visit-day: current-day,
          current-purchase-streak: u0,
          last-purchase-day: u0
        }
      )
    )
    
    ;; Increment global counter
    (var-set total-gym-visits (+ visit-id u1))
    
    (ok visit-id)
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

;; Get purchase details by ID
(define-read-only (get-purchase (purchase-id uint))
  (ok (map-get? purchases { purchase-id: purchase-id }))
)

;; Get gym visit details by ID
(define-read-only (get-gym-visit (visit-id uint))
  (ok (map-get? gym-visits { visit-id: visit-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Calculate purchase-to-visit ratio (returns ratio * 100 for precision)
(define-read-only (calculate-guilt-ratio (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (let
        ((purchase-count (get total-purchases stats))
         (visit-count (get total-gym-visits stats)))
        (if (> visit-count u0)
          (ok (/ (* purchase-count u100) visit-count))
          (if (> purchase-count u0)
            (ok u999999) ;; Maximum guilt: purchases with no visits
            (ok u0)
          )
        )
      )
    err-user-not-found
  )
)

;; Calculate cost per gym visit
(define-read-only (calculate-cost-per-visit (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (let
        ((spent (get total-spent-microstx stats))
         (visit-count (get total-gym-visits stats)))
        (if (> visit-count u0)
          (ok (/ spent visit-count))
          (ok u0)
        )
      )
    err-user-not-found
  )
)

;; Get monthly statistics
(define-read-only (get-monthly-stats (user principal) (month uint))
  (ok (map-get? monthly-stats { user: user, month: month }))
)

;; Get user streak data
(define-read-only (get-user-streaks (user principal))
  (ok (map-get? user-streaks { user: user }))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-purchases: (var-get total-purchases),
    total-gym-visits: (var-get total-gym-visits),
    total-users: (var-get total-users),
    total-spent-microstx: (var-get total-spent-microstx),
    global-ratio: (if (> (var-get total-gym-visits) u0)
      (/ (* (var-get total-purchases) u100) (var-get total-gym-visits))
      u0)
  })
)

;; Get user's purchase at specific index
(define-read-only (get-user-purchase-at-index (user principal) (index uint))
  (match (map-get? user-purchase-list { user: user, index: index })
    purchase-data (ok (some (get purchase-id purchase-data)))
    (ok none)
  )
)

;; Get user's visit at specific index
(define-read-only (get-user-visit-at-index (user principal) (index uint))
  (match (map-get? user-visit-list { user: user, index: index })
    visit-data (ok (some (get visit-id visit-data)))
    (ok none)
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

;; Get current month number
(define-read-only (get-current-month)
  (ok (/ stacks-block-height u4320))
)

