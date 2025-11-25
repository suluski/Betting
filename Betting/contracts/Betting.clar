;; Betting Smart Contract
;; A decentralized oracle for betting on cryptocurrency price movements.

;; Constants
(define-constant ERR-BAD-DEADLINE (err u1))
(define-constant ERR-MARKET-INACTIVE (err u2))
(define-constant ERR-MARKET-CLOSED (err u3))
(define-constant ERR-BAD-WAGER (err u4))
(define-constant ERR-MARKET-MISSING (err u5))
(define-constant ERR-LOW-BALANCE (err u6))
(define-constant ERR-MARKET-LIVE (err u7))
(define-constant ERR-WAGER-MISSING (err u8))
(define-constant ERR-MARKET-UNRESOLVED (err u9))
(define-constant ERR-WAGER-FAILED (err u10))
(define-constant ERR-MARKET-LAPSED (err u11))
(define-constant ERR-MARKET-CURRENT (err u12))
(define-constant ERR-NOT-ALLOWED (err u13))
(define-constant ERR-WAGER-TOO-SMALL (err u14))
(define-constant ERR-WAGER-TOO-LARGE (err u15))
(define-constant ERR-BAD-PARAMS (err u16))

;; Additional Constants for Validation
(define-constant BLOCKS-MAX-DEADLINE u52560) ;; Maximum ~1 year worth of blocks
(define-constant BLOCKS-MIN-DEADLINE u144)   ;; Minimum ~1 day worth of blocks
(define-constant BLOCKS-MAX-EXPIRY u105120) ;; Maximum ~2 years worth of blocks
(define-constant CHARS-MIN-QUERY u10)         ;; Minimum query length

;; Data Variables
(define-data-var app-title (string-ascii 50) "Betcast")
(define-data-var market-counter uint u1)
(define-data-var admin-address principal tx-sender)

;; Configuration
(define-data-var settle-window uint u10000)
(define-data-var wager-floor uint u10)
(define-data-var wager-ceiling uint u1000000)

;; Maps
(define-map price-markets
  { market-id: uint }
  {
    prompt: (string-ascii 256),
    outcome: (optional bool),
    close-height: uint,
    settle-height: uint,
    arbiter: principal
  }
)

(define-map user-wagers
  { market-id: uint, bettor: principal }
  { wager-size: uint, bet-direction: bool }
)

;; Enhanced Private Validation Functions
(define-private (valid-market-id (market-id uint))
  (< market-id (var-get market-counter))
)

(define-private (valid-prompt-length (prompt (string-ascii 256)))
  (and 
    (>= (len prompt) CHARS-MIN-QUERY)
    (<= (len prompt) u256)
  )
)

(define-private (valid-deadline-block (close-height uint))
  (let 
    (
      (blocks-away (- close-height u0))
    )
    (and
      (>= blocks-away BLOCKS-MIN-DEADLINE)
      (<= blocks-away BLOCKS-MAX-DEADLINE)
    )
  )
)

(define-private (valid-expiry-window (close-height uint) (settle-height uint))
  (let
    (
      (expiry-span (- settle-height close-height))
    )
    (and
      (> settle-height close-height)
      (<= expiry-span BLOCKS-MAX-EXPIRY)
    )
  )
)

(define-private (valid-wager-size (amt uint))
  (and
    (>= amt (var-get wager-floor))
    (<= amt (var-get wager-ceiling))
  )
)

;; Public Functions

;; Create a new crypto forecast with enhanced validation
(define-public (init-price-market (prompt (string-ascii 256)) (close-height uint))
  (let
    (
      (market-id (var-get market-counter))
      (settle-height (+ close-height (var-get settle-window)))
    )
    ;; Enhanced input validation
    (asserts! (valid-prompt-length prompt) ERR-BAD-PARAMS)
    (asserts! (valid-deadline-block close-height) ERR-BAD-DEADLINE)
    (asserts! (valid-expiry-window close-height settle-height) ERR-BAD-PARAMS)
    
    (map-set price-markets
      { market-id: market-id }
      {
        prompt: prompt,
        outcome: none,
        close-height: close-height,
        settle-height: settle-height,
        arbiter: tx-sender
      }
    )
    (var-set market-counter (+ market-id u1))
    (ok market-id)
  )
)

;; Place a stake on a crypto forecast with enhanced validation
(define-public (submit-wager (market-id uint) (bet-direction bool) (wager-size uint))
  (let
    (
      (prior-wager (default-to { wager-size: u0, bet-direction: false } 
                      (map-get? user-wagers { market-id: market-id, bettor: tx-sender })))
    )
    ;; Enhanced input validation
    (asserts! (valid-market-id market-id) ERR-MARKET-MISSING)
    (asserts! (valid-wager-size wager-size) ERR-BAD-WAGER)
    (let
      (
        (mkt (unwrap! (map-get? price-markets { market-id: market-id }) ERR-MARKET-MISSING))
        (combined-wager (+ wager-size (get wager-size prior-wager)))
      )
      ;; Additional validation for combined stake amount
      (asserts! (<= combined-wager (var-get wager-ceiling)) ERR-WAGER-TOO-LARGE)
      (asserts! (is-none (get outcome mkt)) ERR-MARKET-CLOSED)
      (asserts! (>= (stx-get-balance tx-sender) wager-size) ERR-LOW-BALANCE)
      
      (map-set user-wagers
        { market-id: market-id, bettor: tx-sender }
        { wager-size: combined-wager, bet-direction: bet-direction }
      )
      (stx-transfer? wager-size tx-sender (as-contract tx-sender))
    )
  )
)

;; Enhanced setter for forecast resolution window with stricter validation
(define-public (update-settle-window (new-window uint))
  (begin
    (asserts! (is-eq tx-sender (var-get admin-address)) ERR-NOT-ALLOWED)
    (asserts! (and 
      (>= new-window u1000)  ;; Minimum ~1 day worth of blocks
      (<= new-window u52560) ;; Maximum ~1 year worth of blocks
    ) ERR-BAD-PARAMS)
    (ok (var-set settle-window new-window))
  )
)

;; Enhanced setter for minimum stake amount with stricter validation
(define-public (update-wager-floor (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get admin-address)) ERR-NOT-ALLOWED)
    (asserts! (and 
      (>= new-amount u1)
      (< new-amount (var-get wager-ceiling))
      (<= new-amount u1000000) ;; Upper limit for minimum stake
    ) ERR-BAD-PARAMS)
    (ok (var-set wager-floor new-amount))
  )
)

;; Enhanced setter for maximum stake amount with stricter validation
(define-public (update-wager-ceiling (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get admin-address)) ERR-NOT-ALLOWED)
    (asserts! (and 
      (> new-amount (var-get wager-floor))
      (<= new-amount u1000000000000)
      (>= new-amount u1000) ;; Lower limit for maximum stake
    ) ERR-BAD-PARAMS)
    (ok (var-set wager-ceiling new-amount))
  )
)

;; Getter for oracle admin
(define-read-only (fetch-admin-address)
  (ok (var-get admin-address))
)

;; Function to transfer oracle admin rights
(define-public (reassign-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin-address)) ERR-NOT-ALLOWED)
    (asserts! (not (is-eq new-admin (var-get admin-address))) ERR-BAD-PARAMS)
    (ok (var-set admin-address new-admin))
  )
)