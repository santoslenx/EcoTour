;; EcoTour Wildlife Tour Management Contract
;; Handles tour bookings, guide management, and conservation impact tracking

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_GUIDE_NOT_FOUND (err u201))
(define-constant ERR_TOUR_NOT_FOUND (err u202))
(define-constant ERR_BOOKING_NOT_FOUND (err u203))
(define-constant ERR_GUIDE_ALREADY_REGISTERED (err u204))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u205))
(define-constant ERR_TOUR_CAPACITY_EXCEEDED (err u206))
(define-constant ERR_TOUR_NOT_AVAILABLE (err u207))
(define-constant ERR_BOOKING_ALREADY_CONFIRMED (err u208))
(define-constant ERR_INVALID_RATING (err u209))
(define-constant ERR_TOUR_NOT_COMPLETED (err u210))
(define-constant ERR_INVALID_DATE (err u211))
(define-constant ERR_GUIDE_NOT_VERIFIED (err u212))

;; Tour status constants
(define-constant STATUS_ACTIVE "active")
(define-constant STATUS_BOOKED "booked")
(define-constant STATUS_CONFIRMED "confirmed")
(define-constant STATUS_IN_PROGRESS "in-progress")
(define-constant STATUS_COMPLETED "completed")
(define-constant STATUS_CANCELLED "cancelled")

;; Guide verification levels
(define-constant VERIFICATION_PENDING "pending")
(define-constant VERIFICATION_BASIC "basic")
(define-constant VERIFICATION_ADVANCED "advanced")
(define-constant VERIFICATION_EXPERT "expert")

;; Conservation impact categories
(define-constant IMPACT_HABITAT_PROTECTION "habitat-protection")
(define-constant IMPACT_COMMUNITY_DEVELOPMENT "community-development")
(define-constant IMPACT_WILDLIFE_MONITORING "wildlife-monitoring")
(define-constant IMPACT_EDUCATION "education")

;; Data variables
(define-data-var platform-admin principal CONTRACT_OWNER)
(define-data-var total-guides uint u0)
(define-data-var total-tours uint u0)
(define-data-var total-bookings uint u0)
(define-data-var platform-fee-rate uint u50) ;; 5% platform fee
(define-data-var conservation-fund-balance uint u0)

;; Guide registration and profile management
(define-map eco-guides
  principal
  {
    name: (string-ascii 100),
    bio: (string-ascii 500),
    specializations: (list 5 (string-ascii 50)),
    locations: (list 10 (string-ascii 100)),
    verification-level: (string-ascii 20),
    rating: uint, ;; Out of 100
    total-tours-completed: uint,
    total-conservation-impact: uint,
    is-active: bool,
    registered-at: uint,
    last-updated: uint,
    conservation-certifications: (list 3 (string-ascii 100))
  }
)

;; Tour offerings
(define-map tours
  uint ;; tour-id
  {
    guide: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    location: (string-ascii 100),
    duration-days: uint,
    max-participants: uint,
    price-per-person: uint,
    conservation-fee: uint,
    available-from: uint,
    available-to: uint,
    carbon-offset-included: bool,
    wildlife-species: (list 10 (string-ascii 50)),
    conservation-activities: (list 5 (string-ascii 100)),
    difficulty-level: (string-ascii 20),
    status: (string-ascii 20),
    created-at: uint,
    current-bookings: uint
  }
)

;; Tour bookings
(define-map bookings
  uint ;; booking-id
  {
    tour-id: uint,
    tourist: principal,
    participants: uint,
    total-cost: uint,
    conservation-contribution: uint,
    platform-fee: uint,
    booking-date: uint,
    tour-date: uint,
    status: (string-ascii 20),
    payment-escrowed: bool,
    carbon-offset-amount: uint,
    special-requirements: (optional (string-ascii 200))
  }
)

;; Tour reviews and ratings
(define-map tour-reviews
  uint ;; booking-id
  {
    booking-id: uint,
    guide: principal,
    reviewer: principal,
    overall-rating: uint,
    guide-knowledge: uint,
    conservation-impact: uint,
    wildlife-sightings: uint,
    review-text: (optional (string-ascii 500)),
    would-recommend: bool,
    reviewed-at: uint
  }
)

;; Conservation impact tracking
(define-map conservation-impacts
  uint ;; impact-id
  {
    tour-id: uint,
    booking-id: uint,
    impact-type: (string-ascii 30),
    impact-description: (string-ascii 200),
    quantified-impact: uint,
    measurement-unit: (string-ascii 20),
    verification-status: (string-ascii 20),
    recorded-at: uint,
    verified-by: (optional principal)
  }
)

;; Admin functions
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR_NOT_AUTHORIZED)
    (var-set platform-admin new-admin)
    (ok true)
  )
)

(define-public (set-platform-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR_NOT_AUTHORIZED)
    (asserts! (<= new-rate u1000) ERR_INVALID_RATING) ;; Max 10%
    (var-set platform-fee-rate new-rate)
    (ok new-rate)
  )
)

;; Guide registration and management
(define-public (register-guide
  (name (string-ascii 100))
  (bio (string-ascii 500))
  (specializations (list 5 (string-ascii 50)))
  (locations (list 10 (string-ascii 100)))
  (conservation-certifications (list 3 (string-ascii 100)))
)
  (begin
    (asserts! (is-none (map-get? eco-guides tx-sender)) ERR_GUIDE_ALREADY_REGISTERED)
    
    (map-set eco-guides tx-sender {
      name: name,
      bio: bio,
      specializations: specializations,
      locations: locations,
      verification-level: VERIFICATION_PENDING,
      rating: u75, ;; Starting rating
      total-tours-completed: u0,
      total-conservation-impact: u0,
      is-active: true,
      registered-at: burn-block-height,
      last-updated: burn-block-height,
      conservation-certifications: conservation-certifications
    })
    
    (var-set total-guides (+ (var-get total-guides) u1))
    (ok tx-sender)
  )
)

(define-public (update-guide-verification
  (guide principal)
  (new-level (string-ascii 20))
)
  (let (
    (guide-info (unwrap! (map-get? eco-guides guide) ERR_GUIDE_NOT_FOUND))
  )
    (begin
      (asserts! (is-eq tx-sender (var-get platform-admin)) ERR_NOT_AUTHORIZED)
      
      (map-set eco-guides guide (merge guide-info {
        verification-level: new-level,
        last-updated: burn-block-height
      }))
      
      (ok new-level)
    )
  )
)

;; Tour creation and management
(define-public (create-tour
  (title (string-ascii 100))
  (description (string-ascii 500))
  (location (string-ascii 100))
  (duration-days uint)
  (max-participants uint)
  (price-per-person uint)
  (conservation-fee uint)
  (available-from uint)
  (available-to uint)
  (carbon-offset-included bool)
  (wildlife-species (list 10 (string-ascii 50)))
  (conservation-activities (list 5 (string-ascii 100)))
  (difficulty-level (string-ascii 20))
)
  (let (
    (tour-id (+ (var-get total-tours) u1))
    (guide-info (unwrap! (map-get? eco-guides tx-sender) ERR_GUIDE_NOT_FOUND))
  )
    (begin
      (asserts! (get is-active guide-info) ERR_NOT_AUTHORIZED)
      (asserts! (not (is-eq (get verification-level guide-info) VERIFICATION_PENDING)) ERR_GUIDE_NOT_VERIFIED)
      (asserts! (> duration-days u0) ERR_INVALID_DATE)
      (asserts! (> max-participants u0) ERR_INVALID_RATING)
      (asserts! (> available-to available-from) ERR_INVALID_DATE)
      
      (map-set tours tour-id {
        guide: tx-sender,
        title: title,
        description: description,
        location: location,
        duration-days: duration-days,
        max-participants: max-participants,
        price-per-person: price-per-person,
        conservation-fee: conservation-fee,
        available-from: available-from,
        available-to: available-to,
        carbon-offset-included: carbon-offset-included,
        wildlife-species: wildlife-species,
        conservation-activities: conservation-activities,
        difficulty-level: difficulty-level,
        status: STATUS_ACTIVE,
        created-at: burn-block-height,
        current-bookings: u0
      })
      
      (var-set total-tours tour-id)
      (ok tour-id)
    )
  )
)

;; Tour booking system
(define-public (book-tour
  (tour-id uint)
  (participants uint)
  (tour-date uint)
  (special-requirements (optional (string-ascii 200)))
)
  (let (
    (booking-id (+ (var-get total-bookings) u1))
    (tour (unwrap! (map-get? tours tour-id) ERR_TOUR_NOT_FOUND))
    (total-cost (* participants (get price-per-person tour)))
    (conservation-contribution (* participants (get conservation-fee tour)))
    (platform-fee (/ (* total-cost (var-get platform-fee-rate)) u10000))
    (carbon-offset (if (get carbon-offset-included tour) (* participants u10) u0)) ;; 10 units per person
  )
    (begin
      (asserts! (is-eq (get status tour) STATUS_ACTIVE) ERR_TOUR_NOT_AVAILABLE)
      (asserts! (>= (get max-participants tour) (+ (get current-bookings tour) participants)) ERR_TOUR_CAPACITY_EXCEEDED)
      (asserts! (and (>= tour-date (get available-from tour)) (<= tour-date (get available-to tour))) ERR_INVALID_DATE)
      (asserts! (> participants u0) ERR_INVALID_RATING)
      
      ;; Create booking record
      (map-set bookings booking-id {
        tour-id: tour-id,
        tourist: tx-sender,
        participants: participants,
        total-cost: total-cost,
        conservation-contribution: conservation-contribution,
        platform-fee: platform-fee,
        booking-date: burn-block-height,
        tour-date: tour-date,
        status: STATUS_BOOKED,
        payment-escrowed: false,
        carbon-offset-amount: carbon-offset,
        special-requirements: special-requirements
      })
      
      ;; Update tour booking count
      (map-set tours tour-id (merge tour {
        current-bookings: (+ (get current-bookings tour) participants)
      }))
      
      (var-set total-bookings booking-id)
      (ok booking-id)
    )
  )
)

;; Payment processing
(define-public (pay-for-booking (booking-id uint))
  (let (
    (booking (unwrap! (map-get? bookings booking-id) ERR_BOOKING_NOT_FOUND))
    (total-payment (+ (get total-cost booking) (get conservation-contribution booking) (get platform-fee booking)))
  )
    (begin
      (asserts! (is-eq tx-sender (get tourist booking)) ERR_NOT_AUTHORIZED)
      (asserts! (is-eq (get status booking) STATUS_BOOKED) ERR_BOOKING_ALREADY_CONFIRMED)
      (asserts! (not (get payment-escrowed booking)) ERR_BOOKING_ALREADY_CONFIRMED)
      
      ;; Transfer payment to contract escrow
      (try! (stx-transfer? total-payment tx-sender (as-contract tx-sender)))
      
      ;; Update booking status
      (map-set bookings booking-id (merge booking {
        status: STATUS_CONFIRMED,
        payment-escrowed: true
      }))
      
      ;; Add conservation contribution to fund
      (var-set conservation-fund-balance (+ (var-get conservation-fund-balance) (get conservation-contribution booking)))
      
      (ok total-payment)
    )
  )
)

;; Tour completion and payment release
(define-public (complete-tour
  (booking-id uint)
  (conservation-impact-data (list 3 {impact-type: (string-ascii 30), description: (string-ascii 200), quantity: uint, unit: (string-ascii 20)}))
)
  (let (
    (booking (unwrap! (map-get? bookings booking-id) ERR_BOOKING_NOT_FOUND))
    (tour (unwrap! (map-get? tours (get tour-id booking)) ERR_TOUR_NOT_FOUND))
    (guide-earnings (- (get total-cost booking) (get platform-fee booking)))
  )
    (begin
      (asserts! (is-eq tx-sender (get guide tour)) ERR_NOT_AUTHORIZED)
      (asserts! (is-eq (get status booking) STATUS_CONFIRMED) ERR_BOOKING_NOT_FOUND)
      (asserts! (get payment-escrowed booking) ERR_INSUFFICIENT_PAYMENT)
      
      ;; Release payment to guide
      (try! (as-contract (stx-transfer? guide-earnings tx-sender (get guide tour))))
      
      ;; Update booking status
      (map-set bookings booking-id (merge booking {
        status: STATUS_COMPLETED
      }))
      
      ;; Record conservation impacts
      (map record-conservation-impact conservation-impact-data)
      
      ;; Update guide statistics
      (let (
        (guide-info (unwrap! (map-get? eco-guides (get guide tour)) ERR_GUIDE_NOT_FOUND))
      )
        (map-set eco-guides (get guide tour) (merge guide-info {
          total-tours-completed: (+ (get total-tours-completed guide-info) u1),
          last-updated: burn-block-height
        }))
      )
      
      (ok true)
    )
  )
)

;; Review and rating system
(define-public (rate-tour
  (booking-id uint)
  (overall-rating uint)
  (guide-knowledge uint)
  (conservation-impact uint)
  (wildlife-sightings uint)
  (review-text (optional (string-ascii 500)))
  (would-recommend bool)
)
  (let (
    (booking (unwrap! (map-get? bookings booking-id) ERR_BOOKING_NOT_FOUND))
    (tour (unwrap! (map-get? tours (get tour-id booking)) ERR_TOUR_NOT_FOUND))
  )
    (begin
      (asserts! (is-eq tx-sender (get tourist booking)) ERR_NOT_AUTHORIZED)
      (asserts! (is-eq (get status booking) STATUS_COMPLETED) ERR_TOUR_NOT_COMPLETED)
      (asserts! (and (>= overall-rating u1) (<= overall-rating u100)) ERR_INVALID_RATING)
      (asserts! (and (>= guide-knowledge u1) (<= guide-knowledge u100)) ERR_INVALID_RATING)
      (asserts! (and (>= conservation-impact u1) (<= conservation-impact u100)) ERR_INVALID_RATING)
      (asserts! (and (>= wildlife-sightings u1) (<= wildlife-sightings u100)) ERR_INVALID_RATING)
      
      ;; Create review record
      (map-set tour-reviews booking-id {
        booking-id: booking-id,
        guide: (get guide tour),
        reviewer: tx-sender,
        overall-rating: overall-rating,
        guide-knowledge: guide-knowledge,
        conservation-impact: conservation-impact,
        wildlife-sightings: wildlife-sightings,
        review-text: review-text,
        would-recommend: would-recommend,
        reviewed-at: burn-block-height
      })
      
      ;; Update guide rating (simplified average)
      (let (
        (guide-info (unwrap! (map-get? eco-guides (get guide tour)) ERR_GUIDE_NOT_FOUND))
        (current-rating (get rating guide-info))
        (tours-completed (get total-tours-completed guide-info))
        (new-rating (if (> tours-completed u0)
                      (/ (+ (* current-rating tours-completed) overall-rating) (+ tours-completed u1))
                      overall-rating))
      )
        (map-set eco-guides (get guide tour) (merge guide-info {
          rating: new-rating,
          last-updated: burn-block-height
        }))
      )
      
      (ok overall-rating)
    )
  )
)

;; Read-only functions

;; Get guide information
(define-read-only (get-guide-info (guide principal))
  (map-get? eco-guides guide)
)

;; Get tour details
(define-read-only (get-tour (tour-id uint))
  (map-get? tours tour-id)
)

;; Get booking details
(define-read-only (get-booking (booking-id uint))
  (map-get? bookings booking-id)
)

;; Get tour review
(define-read-only (get-tour-review (booking-id uint))
  (map-get? tour-reviews booking-id)
)

;; Get conservation impact
(define-read-only (get-conservation-impact (impact-id uint))
  (map-get? conservation-impacts impact-id)
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-guides: (var-get total-guides),
    total-tours: (var-get total-tours),
    total-bookings: (var-get total-bookings),
    conservation-fund-balance: (var-get conservation-fund-balance)
  }
)

;; Private helper functions

(define-private (record-conservation-impact (impact-data {impact-type: (string-ascii 30), description: (string-ascii 200), quantity: uint, unit: (string-ascii 20)}))
  (let (
    (impact-id (+ (var-get total-bookings) u1)) ;; Simplified impact ID
  )
    (begin
      (map-set conservation-impacts impact-id {
        tour-id: u0, ;; Would be set properly in full implementation
        booking-id: u0, ;; Would be set properly in full implementation
        impact-type: (get impact-type impact-data),
        impact-description: (get description impact-data),
        quantified-impact: (get quantity impact-data),
        measurement-unit: (get unit impact-data),
        verification-status: "recorded",
        recorded-at: burn-block-height,
        verified-by: none
      })
      true
    )
  )
)

;; title: tour-management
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

