;; Cooperative Transport Payments Smart Contract
;; A decentralized payment system for transport cooperatives with automatic revenue splitting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-ride-not-active (err u105))
(define-constant err-ride-already-completed (err u106))
(define-constant err-driver-not-registered (err u107))
(define-constant err-driver-inactive (err u108))
(define-constant err-invalid-percentage (err u109))
(define-constant err-ride-already-started (err u110))
(define-constant err-already-registered (err u111))

;; Data Variables
(define-data-var minimum-fare uint u1000000) ;; 1 STX minimum
(define-data-var driver-percentage uint u75) ;; 75% to driver
(define-data-var cooperative-percentage uint u25) ;; 25% to cooperative
(define-data-var total-rides uint u0)
(define-data-var total-revenue uint u0)
(define-data-var cooperative-balance uint u0)

;; Data Maps
(define-map passenger-balances principal uint)
(define-map driver-info principal {
  active: bool,
  total-earnings: uint,
  completed-rides: uint,
  withdrawal-balance: uint,
  registration-block: uint
})

(define-map ride-bookings uint {
  passenger: principal,
  driver: principal,
  fare-amount: uint,
  pickup-location: (string-ascii 100),
  dropoff-location: (string-ascii 100),
  status: (string-ascii 20),
  booking-block: uint,
  completion-block: uint
})

(define-map passenger-ride-history principal (list 50 uint))
(define-map driver-ride-history principal (list 50 uint))

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (calculate-driver-share (fare uint))
  (/ (* fare (var-get driver-percentage)) u100)
)

(define-private (calculate-cooperative-share (fare uint))
  (/ (* fare (var-get cooperative-percentage)) u100)
)

;; Read-Only Functions
(define-read-only (get-passenger-balance (passenger principal))
  (default-to u0 (map-get? passenger-balances passenger))
)

(define-read-only (get-driver-info (driver principal))
  (map-get? driver-info driver)
)

(define-read-only (get-ride-details (ride-id uint))
  (map-get? ride-bookings ride-id)
)

(define-read-only (get-minimum-fare)
  (var-get minimum-fare)
)

(define-read-only (get-revenue-split)
  {
    driver-percentage: (var-get driver-percentage),
    cooperative-percentage: (var-get cooperative-percentage)
  }
)

(define-read-only (get-total-rides)
  (var-get total-rides)
)

(define-read-only (get-total-revenue)
  (var-get total-revenue)
)

(define-read-only (get-cooperative-balance)
  (var-get cooperative-balance)
)

(define-read-only (get-passenger-ride-history (passenger principal))
  (default-to (list) (map-get? passenger-ride-history passenger))
)

(define-read-only (get-driver-ride-history (driver principal))
  (default-to (list) (map-get? driver-ride-history driver))
)

;; Public Functions - Passenger Operations
(define-public (deposit-funds (amount uint))
  (let
    (
      (current-balance (get-passenger-balance tx-sender))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set passenger-balances tx-sender (+ current-balance amount))
    (ok true)
  )
)

(define-public (book-ride 
    (driver principal) 
    (fare uint) 
    (pickup (string-ascii 100)) 
    (dropoff (string-ascii 100))
  )
  (let
    (
      (passenger-balance (get-passenger-balance tx-sender))
      (ride-id (+ (var-get total-rides) u1))
      (driver-data (unwrap! (map-get? driver-info driver) err-driver-not-registered))
    )
    (asserts! (>= fare (var-get minimum-fare)) err-invalid-amount)
    (asserts! (>= passenger-balance fare) err-insufficient-funds)
    (asserts! (get active driver-data) err-driver-inactive)
    
    ;; Deduct fare from passenger balance
    (map-set passenger-balances tx-sender (- passenger-balance fare))
    
    ;; Create ride booking
    (map-set ride-bookings ride-id {
      passenger: tx-sender,
      driver: driver,
      fare-amount: fare,
      pickup-location: pickup,
      dropoff-location: dropoff,
      status: "booked",
      booking-block: stacks-block-height,
      completion-block: u0
    })
    
    ;; Update ride histories
    (map-set passenger-ride-history tx-sender 
      (unwrap-panic (as-max-len? 
        (append (get-passenger-ride-history tx-sender) ride-id) 
        u50
      ))
    )
    (map-set driver-ride-history driver 
      (unwrap-panic (as-max-len? 
        (append (get-driver-ride-history driver) ride-id) 
        u50
      ))
    )
    
    (var-set total-rides ride-id)
    (ok ride-id)
  )
)

(define-public (cancel-ride (ride-id uint))
  (let
    (
      (ride (unwrap! (map-get? ride-bookings ride-id) err-not-found))
      (passenger-balance (get-passenger-balance tx-sender))
    )
    (asserts! (is-eq tx-sender (get passenger ride)) err-unauthorized)
    (asserts! (is-eq (get status ride) "booked") err-ride-already-started)
    
    ;; Refund passenger
    (map-set passenger-balances tx-sender (+ passenger-balance (get fare-amount ride)))
    
    ;; Update ride status
    (map-set ride-bookings ride-id (merge ride { status: "cancelled" }))
    (ok true)
  )
)

(define-public (withdraw-passenger-balance (amount uint))
  (let
    (
      (balance (get-passenger-balance tx-sender))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= balance amount) err-insufficient-funds)
    
    (map-set passenger-balances tx-sender (- balance amount))
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (ok true)
  )
)

;; Public Functions - Driver Operations
(define-public (register-driver)
  (let
    (
      (existing-driver (map-get? driver-info tx-sender))
    )
    (asserts! (is-none existing-driver) err-already-registered)
    
    (map-set driver-info tx-sender {
      active: true,
      total-earnings: u0,
      completed-rides: u0,
      withdrawal-balance: u0,
      registration-block: stacks-block-height
    })
    (ok true)
  )
)

(define-public (complete-ride (ride-id uint))
  (let
    (
      (ride (unwrap! (map-get? ride-bookings ride-id) err-not-found))
      (driver-data (unwrap! (map-get? driver-info tx-sender) err-driver-not-registered))
      (fare (get fare-amount ride))
      (driver-share (calculate-driver-share fare))
      (coop-share (calculate-cooperative-share fare))
    )
    (asserts! (is-eq tx-sender (get driver ride)) err-unauthorized)
    (asserts! (is-eq (get status ride) "booked") err-ride-not-active)
    (asserts! (get active driver-data) err-driver-inactive)
    
    ;; Update ride status
    (map-set ride-bookings ride-id (merge ride { 
      status: "completed",
      completion-block: stacks-block-height
    }))
    
    ;; Update driver earnings
    (map-set driver-info tx-sender (merge driver-data {
      total-earnings: (+ (get total-earnings driver-data) driver-share),
      completed-rides: (+ (get completed-rides driver-data) u1),
      withdrawal-balance: (+ (get withdrawal-balance driver-data) driver-share)
    }))
    
    ;; Update cooperative balance
    (var-set cooperative-balance (+ (var-get cooperative-balance) coop-share))
    
    ;; Update total revenue
    (var-set total-revenue (+ (var-get total-revenue) fare))
    
    (ok true)
  )
)

(define-public (withdraw-driver-earnings (amount uint))
  (let
    (
      (driver-data (unwrap! (map-get? driver-info tx-sender) err-driver-not-registered))
      (available-balance (get withdrawal-balance driver-data))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= available-balance amount) err-insufficient-funds)
    
    (map-set driver-info tx-sender (merge driver-data {
      withdrawal-balance: (- available-balance amount)
    }))
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (ok true)
  )
)

;; Public Functions - Admin Operations
(define-public (set-minimum-fare (new-fare uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-fare u0) err-invalid-amount)
    (var-set minimum-fare new-fare)
    (ok true)
  )
)

(define-public (set-revenue-split (driver-pct uint) (coop-pct uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-eq (+ driver-pct coop-pct) u100) err-invalid-percentage)
    (var-set driver-percentage driver-pct)
    (var-set cooperative-percentage coop-pct)
    (ok true)
  )
)

(define-public (deactivate-driver (driver principal))
  (let
    (
      (driver-data (unwrap! (map-get? driver-info driver) err-driver-not-registered))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set driver-info driver (merge driver-data { active: false }))
    (ok true)
  )
)

(define-public (activate-driver (driver principal))
  (let
    (
      (driver-data (unwrap! (map-get? driver-info driver) err-driver-not-registered))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set driver-info driver (merge driver-data { active: true }))
    (ok true)
  )
)

(define-public (withdraw-cooperative-balance (amount uint))
  (let
    (
      (coop-balance (var-get cooperative-balance))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= coop-balance amount) err-insufficient-funds)
    
    (var-set cooperative-balance (- coop-balance amount))
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (ok true)
  )
)

;; title: transport-payments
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

