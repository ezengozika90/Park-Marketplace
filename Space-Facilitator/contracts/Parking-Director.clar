;; Decentralized Parking Space Management System Smart Contract
;;
;; A comprehensive blockchain-based platform for parking space allocation, reservation,
;; and payment processing. This contract enables property owners to list parking spots,
;; users to reserve and pay for parking sessions, and provides automated revenue distribution
;; with reputation tracking and performance analytics.

;; Contract administrator address
(define-constant contract-administrator tx-sender)

;; Error constants for transaction validation and failure handling
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PARKING-SPOT-NOT-FOUND (err u101))
(define-constant ERR-PARKING-SPOT-OCCUPIED (err u102))
(define-constant ERR-PARKING-SPOT-AVAILABLE (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-RESERVATION-ALREADY-EXISTS (err u105))
(define-constant ERR-RESERVATION-NOT-FOUND (err u106))
(define-constant ERR-RESERVATION-EXPIRED (err u107))
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-INVALID-TIMESTAMP (err u109))
(define-constant ERR-PARKING-SPOT-DISABLED (err u110))
(define-constant ERR-ALREADY-CHECKED-OUT (err u111))
(define-constant ERR-INVALID-SPOT-CATEGORY (err u112))
(define-constant ERR-INVALID-PARAMETERS (err u113))

;; Parking spot category identifiers
(define-constant category-standard u1)
(define-constant category-accessible u2)
(define-constant category-electric-vehicle u3)
(define-constant category-premium u4)

;; System configuration and state tracking variables
(define-data-var next-parking-spot-id uint u1)
(define-data-var next-reservation-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var accumulated-platform-revenue uint u0)
(define-data-var default-hourly-rate uint u1000000)
(define-data-var overstay-penalty-rate uint u500000)
(define-data-var maximum-reservation-duration uint u86400)

;; Core data structure for parking spot registry
(define-map parking-spot-registry
  { parking-spot-id: uint }
  {
    spot-owner: principal,
    geographic-location: (string-ascii 100),
    spot-category: uint,
    hourly-pricing: uint,
    currently-occupied: bool,
    operational-status: bool,
    current-occupant: (optional principal),
    occupancy-start-time: (optional uint),
    active-reservation-id: (optional uint)
  }
)

;; Reservation tracking and management data structure
(define-map reservation-registry
  { reservation-identifier: uint }
  {
    reserving-customer: principal,
    reserved-spot-id: uint,
    reservation-start-time: uint,
    reservation-end-time: uint,
    prepaid-amount: uint,
    reservation-active: bool,
    reservation-utilized: bool
  }
)

;; User balance ledger for parking credits and payments
(define-map user-account-balances
  { user-account: principal }
  { account-balance: uint }
)

;; Historical parking session archive
(define-map parking-session-history
  { session-identifier: uint }
  {
    session-user: principal,
    session-spot-id: uint,
    session-start-timestamp: uint,
    session-end-timestamp: (optional uint),
    session-total-cost: uint,
    session-completed: bool
  }
)

;; User activity and reputation tracking metrics
(define-map user-activity-metrics
  { tracked-user: principal }
  {
    completed-sessions-count: uint,
    lifetime-expenditure: uint,
    accumulated-penalties: uint,
    user-reputation-score: uint
  }
)

;; Parking spot performance and utilization analytics
(define-map spot-performance-analytics
  { analyzed-spot-id: uint }
  {
    total-sessions-hosted: uint,
    total-revenue-generated: uint,
    average-session-duration: uint,
    last-maintenance-timestamp: uint
  }
)

;; Read-only function to retrieve parking spot details
(define-read-only (get-parking-spot-details (spot-id uint))
  (map-get? parking-spot-registry { parking-spot-id: spot-id })
)

;; Read-only function to fetch reservation information
(define-read-only (get-reservation-details (reservation-id uint))
  (map-get? reservation-registry { reservation-identifier: reservation-id })
)

;; Read-only function to check user account balance with zero default
(define-read-only (get-user-account-balance (user-account principal))
  (default-to u0 (get account-balance (map-get? user-account-balances { user-account: user-account })))
)

;; Read-only function to get current blockchain timestamp approximation
(define-read-only (get-current-timestamp)
  block-height
)

;; Read-only function to calculate parking session cost based on duration and spot rate
(define-read-only (calculate-parking-cost (spot-id uint) (parking-duration uint))
  (match (map-get? parking-spot-registry { parking-spot-id: spot-id })
    spot-information (let
      (
        (applicable-rate (get hourly-pricing spot-information))
        (billable-hours (/ (+ parking-duration u3599) u3600))
      )
      (ok (* billable-hours applicable-rate))
    )
    ERR-PARKING-SPOT-NOT-FOUND
  )
)

;; Read-only function to verify parking spot availability for specified time range
(define-read-only (check-spot-availability (spot-id uint) (requested-start uint) (requested-end uint))
  (match (map-get? parking-spot-registry { parking-spot-id: spot-id })
    spot-information (and
      (get operational-status spot-information)
      (not (get currently-occupied spot-information))
      (is-none (get active-reservation-id spot-information))
    )
    false
  )
)

;; Read-only function to retrieve user parking statistics and history
(define-read-only (get-user-activity-history (user-account principal))
  (map-get? user-activity-metrics { tracked-user: user-account })
)

;; Read-only function to fetch parking spot performance analytics
(define-read-only (get-spot-performance-metrics (spot-id uint))
  (map-get? spot-performance-analytics { analyzed-spot-id: spot-id })
)

;; Read-only function to query total platform revenue accumulated
(define-read-only (get-total-platform-revenue)
  (var-get accumulated-platform-revenue)
)

;; Read-only function to get system-wide default hourly parking rate
(define-read-only (get-default-hourly-rate)
  (var-get default-hourly-rate)
)

;; Read-only function to retrieve current penalty rate for overstays
(define-read-only (get-overstay-penalty-rate)
  (var-get overstay-penalty-rate)
)

;; Read-only function to get maximum allowed reservation time period
(define-read-only (get-maximum-reservation-duration)
  (var-get maximum-reservation-duration)
)

;; Private validation function to verify spot identifier is within valid range
(define-private (validate-spot-identifier (spot-id uint))
  (and (> spot-id u0) (<= spot-id u1000000))
)

;; Private validation function to verify reservation identifier is within valid range
(define-private (validate-reservation-identifier (reservation-id uint))
  (and (> reservation-id u0) (<= reservation-id u1000000))
)

;; Private validation function to ensure location string meets requirements
(define-private (validate-location-string (location-description (string-ascii 100)))
  (and (> (len location-description) u0) (<= (len location-description) u100))
)

;; Private validation function to confirm spot category matches defined types
(define-private (validate-spot-category (category-type uint))
  (or (is-eq category-type category-standard)
      (is-eq category-type category-accessible)
      (is-eq category-type category-electric-vehicle)
      (is-eq category-type category-premium))
)

;; Private helper function to update user statistics after parking session
(define-private (update-user-activity-statistics (user-account principal) (session-cost uint) (applied-penalty uint))
  (let
    (
      (existing-metrics (default-to 
        { completed-sessions-count: u0, lifetime-expenditure: u0, accumulated-penalties: u0, user-reputation-score: u100 }
        (map-get? user-activity-metrics { tracked-user: user-account })
      ))
      (updated-session-count (+ (get completed-sessions-count existing-metrics) u1))
      (updated-total-spent (+ (get lifetime-expenditure existing-metrics) session-cost))
      (updated-penalties (+ (get accumulated-penalties existing-metrics) applied-penalty))
      (reputation-adjustment (if (> applied-penalty u0) u95 u105))
      (calculated-reputation (/ (* (get user-reputation-score existing-metrics) reputation-adjustment) u100))
      (final-reputation (if (> calculated-reputation u200) u200 calculated-reputation))
    )
    (map-set user-activity-metrics { tracked-user: user-account }
      {
        completed-sessions-count: updated-session-count,
        lifetime-expenditure: updated-total-spent,
        accumulated-penalties: updated-penalties,
        user-reputation-score: final-reputation
      }
    )
  )
)

;; Private helper function to update spot analytics after session completion
(define-private (update-spot-performance-data (spot-id uint) (session-revenue uint) (session-duration uint))
  (let
    (
      (existing-analytics (default-to 
        { total-sessions-hosted: u0, total-revenue-generated: u0, average-session-duration: u0, last-maintenance-timestamp: u0 }
        (map-get? spot-performance-analytics { analyzed-spot-id: spot-id })
      ))
      (updated-sessions (+ (get total-sessions-hosted existing-analytics) u1))
      (updated-revenue (+ (get total-revenue-generated existing-analytics) session-revenue))
      (recalculated-average (/ (+ (* (get average-session-duration existing-analytics) (get total-sessions-hosted existing-analytics)) session-duration) updated-sessions))
    )
    (map-set spot-performance-analytics { analyzed-spot-id: spot-id }
      {
        total-sessions-hosted: updated-sessions,
        total-revenue-generated: updated-revenue,
        average-session-duration: recalculated-average,
        last-maintenance-timestamp: (get last-maintenance-timestamp existing-analytics)
      }
    )
  )
)

;; Public function to register a new parking spot with location and pricing
(define-public (register-new-parking-spot (location-description (string-ascii 100)) (category-type uint) (hourly-rate uint))
  (let
    (
      (assigned-spot-id (var-get next-parking-spot-id))
    )
    (asserts! (validate-location-string location-description) ERR-INVALID-PARAMETERS)
    (asserts! (validate-spot-category category-type) ERR-INVALID-SPOT-CATEGORY)
    (asserts! (> hourly-rate u0) ERR-INVALID-AMOUNT)
    
    (map-set parking-spot-registry { parking-spot-id: assigned-spot-id }
      {
        spot-owner: tx-sender,
        geographic-location: location-description,
        spot-category: category-type,
        hourly-pricing: hourly-rate,
        currently-occupied: false,
        operational-status: true,
        current-occupant: none,
        occupancy-start-time: none,
        active-reservation-id: none
      }
    )
    
    (var-set next-parking-spot-id (+ assigned-spot-id u1))
    (ok assigned-spot-id)
  )
)

;; Public function to modify existing parking spot configuration (owner restricted)
(define-public (modify-parking-spot-settings (spot-id uint) (updated-rate uint) (enabled-status bool))
  (begin
    (asserts! (validate-spot-identifier spot-id) ERR-INVALID-PARAMETERS)
    (asserts! (> updated-rate u0) ERR-INVALID-AMOUNT)
    
    (match (map-get? parking-spot-registry { parking-spot-id: spot-id })
      spot-information (begin
        (asserts! (is-eq tx-sender (get spot-owner spot-information)) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set parking-spot-registry { parking-spot-id: spot-id }
          (merge spot-information { 
            hourly-pricing: updated-rate,
            operational-status: enabled-status
          })
        )
        (ok true)
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; Public function to deposit funds into user account for parking transactions
(define-public (add-funds-to-account (deposit-amount uint))
  (let
    (
      (existing-balance (get-user-account-balance tx-sender))
    )
    (asserts! (> deposit-amount u0) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))
    
    (map-set user-account-balances { user-account: tx-sender }
      { account-balance: (+ existing-balance deposit-amount) }
    )
    
    (var-set accumulated-platform-revenue (+ (var-get accumulated-platform-revenue) deposit-amount))
    
    (ok true)
  )
)

;; Public function to withdraw available balance from user account
(define-public (withdraw-account-balance (withdrawal-amount uint))
  (let
    (
      (existing-balance (get-user-account-balance tx-sender))
    )
    (asserts! (<= withdrawal-amount existing-balance) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> withdrawal-amount u0) ERR-INVALID-AMOUNT)
    
    (map-set user-account-balances { user-account: tx-sender }
      { account-balance: (- existing-balance withdrawal-amount) }
    )
    
    (var-set accumulated-platform-revenue (- (var-get accumulated-platform-revenue) withdrawal-amount))
    
    (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender))
  )
)

;; Public function to create advance reservation for parking spot
(define-public (create-parking-reservation (spot-id uint) (reservation-start uint) (reservation-duration uint))
  (let
    (
      (assigned-reservation-id (var-get next-reservation-id))
      (calculated-end-time (+ reservation-start reservation-duration))
      (cost-calculation (calculate-parking-cost spot-id reservation-duration))
    )
    (asserts! (validate-spot-identifier spot-id) ERR-INVALID-PARAMETERS)
    (asserts! (<= reservation-duration (var-get maximum-reservation-duration)) ERR-INVALID-TIMESTAMP)
    (asserts! (>= reservation-start (get-current-timestamp)) ERR-INVALID-TIMESTAMP)
    (asserts! (check-spot-availability spot-id reservation-start calculated-end-time) ERR-PARKING-SPOT-OCCUPIED)
    
    (match cost-calculation
      calculated-cost (begin
        (asserts! (>= (get-user-account-balance tx-sender) calculated-cost) ERR-INSUFFICIENT-FUNDS)
        
        (map-set user-account-balances { user-account: tx-sender }
          { account-balance: (- (get-user-account-balance tx-sender) calculated-cost) }
        )
        
        (map-set reservation-registry { reservation-identifier: assigned-reservation-id }
          {
            reserving-customer: tx-sender,
            reserved-spot-id: spot-id,
            reservation-start-time: reservation-start,
            reservation-end-time: calculated-end-time,
            prepaid-amount: calculated-cost,
            reservation-active: true,
            reservation-utilized: false
          }
        )
        
        (match (map-get? parking-spot-registry { parking-spot-id: spot-id })
          spot-information (map-set parking-spot-registry { parking-spot-id: spot-id }
            (merge spot-information { active-reservation-id: (some assigned-reservation-id) })
          )
          false
        )
        
        (var-set next-reservation-id (+ assigned-reservation-id u1))
        (ok assigned-reservation-id)
      )
      error-result (err error-result)
    )
  )
)

;; Public function to cancel existing reservation with partial refund processing
(define-public (cancel-parking-reservation (reservation-id uint))
  (begin
    (asserts! (validate-reservation-identifier reservation-id) ERR-INVALID-PARAMETERS)
    
    (match (map-get? reservation-registry { reservation-identifier: reservation-id })
      reservation-information (begin
        (asserts! (is-eq tx-sender (get reserving-customer reservation-information)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (get reservation-active reservation-information) ERR-RESERVATION-NOT-FOUND)
        (asserts! (not (get reservation-utilized reservation-information)) ERR-RESERVATION-NOT-FOUND)
        
        (let
          (
            (timestamp-now (get-current-timestamp))
            (scheduled-start (get reservation-start-time reservation-information))
            (prepaid-cost (get prepaid-amount reservation-information))
            (refund-amount (if (> scheduled-start timestamp-now)
                      (/ (* prepaid-cost u80) u100)
                      u0))
          )
          
          (if (> refund-amount u0)
            (map-set user-account-balances { user-account: tx-sender }
              { account-balance: (+ (get-user-account-balance tx-sender) refund-amount) }
            )
            true
          )
          
          (map-set reservation-registry { reservation-identifier: reservation-id }
            (merge reservation-information { reservation-active: false })
          )
          
          (match (map-get? parking-spot-registry { parking-spot-id: (get reserved-spot-id reservation-information) })
            spot-information (map-set parking-spot-registry { parking-spot-id: (get reserved-spot-id reservation-information) }
              (merge spot-information { active-reservation-id: none })
            )
            false
          )
          
          (ok refund-amount)
        )
      )
      ERR-RESERVATION-NOT-FOUND
    )
  )
)

;; Public function to initiate parking session by checking into spot
(define-public (initiate-parking-session (spot-id uint))
  (begin
    (asserts! (validate-spot-identifier spot-id) ERR-INVALID-PARAMETERS)
    
    (match (map-get? parking-spot-registry { parking-spot-id: spot-id })
      spot-information (begin
        (asserts! (get operational-status spot-information) ERR-PARKING-SPOT-DISABLED)
        (asserts! (not (get currently-occupied spot-information)) ERR-PARKING-SPOT-OCCUPIED)
        
        (let
          (
            (timestamp-now (get-current-timestamp))
            (assigned-session-id (var-get next-session-id))
            (reservation-exists (is-some (get active-reservation-id spot-information)))
          )
          
          (if reservation-exists
            (match (get active-reservation-id spot-information)
              existing-reservation-id (match (map-get? reservation-registry { reservation-identifier: existing-reservation-id })
                reservation-data (begin
                  (asserts! (is-eq tx-sender (get reserving-customer reservation-data)) ERR-UNAUTHORIZED-ACCESS)
                  (asserts! (get reservation-active reservation-data) ERR-RESERVATION-EXPIRED)
                  (asserts! (<= (get reservation-start-time reservation-data) timestamp-now) ERR-INVALID-TIMESTAMP)
                  (asserts! (>= (get reservation-end-time reservation-data) timestamp-now) ERR-RESERVATION-EXPIRED)
                  
                  (map-set reservation-registry { reservation-identifier: existing-reservation-id }
                    (merge reservation-data { reservation-utilized: true })
                  )
                  true
                )
                false
              )
              true
            )
            true
          )
          
          (map-set parking-session-history { session-identifier: assigned-session-id }
            {
              session-user: tx-sender,
              session-spot-id: spot-id,
              session-start-timestamp: timestamp-now,
              session-end-timestamp: none,
              session-total-cost: u0,
              session-completed: false
            }
          )
          
          (map-set parking-spot-registry { parking-spot-id: spot-id }
            (merge spot-information {
              currently-occupied: true,
              current-occupant: (some tx-sender),
              occupancy-start-time: (some timestamp-now)
            })
          )
          
          (var-set next-session-id (+ assigned-session-id u1))
          (ok assigned-session-id)
        )
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; Public function to complete parking session and process final payment
(define-public (complete-parking-session (spot-id uint))
  (begin
    (asserts! (validate-spot-identifier spot-id) ERR-INVALID-PARAMETERS)
    
    (match (map-get? parking-spot-registry { parking-spot-id: spot-id })
      spot-information (begin
        (asserts! (get currently-occupied spot-information) ERR-PARKING-SPOT-AVAILABLE)
        (asserts! (is-eq (some tx-sender) (get current-occupant spot-information)) ERR-UNAUTHORIZED-ACCESS)
        
        (let
          (
            (timestamp-checkout (get-current-timestamp))
            (timestamp-checkin (unwrap! (get occupancy-start-time spot-information) ERR-INVALID-TIMESTAMP))
            (total-duration (- timestamp-checkout timestamp-checkin))
            (cost-calculation (calculate-parking-cost spot-id total-duration))
            (property-owner (get spot-owner spot-information))
          )
          
          (match cost-calculation
            calculated-session-cost (begin
              (let
                (
                  (available-balance (get-user-account-balance tx-sender))
                  (penalty-amount (if (> calculated-session-cost available-balance) 
                            (* (var-get overstay-penalty-rate) (/ (- calculated-session-cost available-balance) (get hourly-pricing spot-information)))
                            u0))
                  (final-total-cost (+ calculated-session-cost penalty-amount))
                  (owner-revenue-share (/ (* calculated-session-cost u90) u100))
                  (platform-commission (- calculated-session-cost owner-revenue-share))
                )
                
                (if (>= available-balance final-total-cost)
                  (begin
                    (map-set user-account-balances { user-account: tx-sender }
                      { account-balance: (- available-balance final-total-cost) }
                    )
                    
                    (map-set user-account-balances { user-account: property-owner }
                      { account-balance: (+ (get-user-account-balance property-owner) owner-revenue-share) }
                    )
                  )
                  (begin
                    (map-set user-account-balances { user-account: tx-sender }
                      { account-balance: u0 }
                    )
                    
                    (let ((partial-owner-payment (/ (* available-balance u90) u100)))
                      (map-set user-account-balances { user-account: property-owner }
                        { account-balance: (+ (get-user-account-balance property-owner) partial-owner-payment) }
                      )
                    )
                  )
                )
                
                (map-set parking-spot-registry { parking-spot-id: spot-id }
                  (merge spot-information {
                    currently-occupied: false,
                    current-occupant: none,
                    occupancy-start-time: none,
                    active-reservation-id: none
                  })
                )
                
                (update-user-activity-statistics tx-sender final-total-cost penalty-amount)
                (update-spot-performance-data spot-id calculated-session-cost total-duration)
                
                (ok { total-cost: final-total-cost, session-duration: total-duration, penalty-applied: penalty-amount })
              )
            )
            error-result (err error-result)
          )
        )
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; Public function for emergency spot unlock (administrator access only)
(define-public (emergency-spot-release (spot-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-spot-identifier spot-id) ERR-INVALID-PARAMETERS)
    
    (match (map-get? parking-spot-registry { parking-spot-id: spot-id })
      spot-information (begin
        (map-set parking-spot-registry { parking-spot-id: spot-id }
          (merge spot-information {
            currently-occupied: false,
            current-occupant: none,
            occupancy-start-time: none,
            active-reservation-id: none
          })
        )
        (ok true)
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; Public function to adjust system-wide pricing parameters (administrator access only)
(define-public (update-system-pricing (updated-base-rate uint) (updated-penalty-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> updated-base-rate u0) ERR-INVALID-AMOUNT)
    (asserts! (> updated-penalty-rate u0) ERR-INVALID-AMOUNT)
    
    (var-set default-hourly-rate updated-base-rate)
    (var-set overstay-penalty-rate updated-penalty-rate)
    (ok true)
  )
)

;; Public function to configure maximum reservation time limit (administrator access only)
(define-public (configure-reservation-time-limit (maximum-duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> maximum-duration u0) ERR-INVALID-TIMESTAMP)
    
    (var-set maximum-reservation-duration maximum-duration)
    (ok true)
  )
)