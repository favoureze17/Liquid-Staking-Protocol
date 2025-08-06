;; AquaFlow Liquid Staking Protocol
;; A liquid staking contract for the Stacks ecosystem

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-POOL-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-STAKED (err u105))
(define-constant ERR-NOT-STAKED (err u106))
(define-constant ERR-MINIMUM-STAKE (err u107))

;; Contract variables
(define-data-var total-deposited uint u0)
(define-data-var yield-rate uint u100) ;; 1% per 1000 blocks
(define-data-var minimum-deposit uint u1000000) ;; 1 STX minimum
(define-data-var protocol-paused bool false)
(define-data-var last-distribution-block uint u0)

;; Data maps
(define-map staker-positions
  { staker: principal }
  {
    deposit-amount: uint,
    deposit-block: uint,
    last-harvest-block: uint,
    aqua-tokens: uint
  }
)

(define-map yield-pools
  { pool-id: uint }
  {
    pool-deposits: uint,
    multiplier: uint,
    is-active: bool
  }
)

(define-map staker-pool-positions
  { staker: principal, pool-id: uint }
  {
    pool-amount: uint,
    entry-block: uint,
    last-harvest-block: uint
  }
)

;; AquaFlow liquid token supply (represents deposited STX)
(define-fungible-token aqua-flow-token)

;; Read-only functions
(define-read-only (get-staker-position (staker principal))
  (map-get? staker-positions { staker: staker })
)

(define-read-only (get-total-deposited)
  (var-get total-deposited)
)

(define-read-only (get-yield-rate)
  (var-get yield-rate)
)

(define-read-only (get-protocol-info)
  {
    total-deposited: (var-get total-deposited),
    yield-rate: (var-get yield-rate),
    minimum-deposit: (var-get minimum-deposit),
    paused: (var-get protocol-paused),
    last-distribution-block: (var-get last-distribution-block)
  }
)

(define-read-only (calculate-pending-yield (staker principal))
  (let (
    (position (unwrap! (get-staker-position staker) u0))
    (blocks-passed (- block-height (get last-harvest-block position)))
    (deposit-amount (get deposit-amount position))
  )
    (/ (* deposit-amount (var-get yield-rate) blocks-passed) u100000)
  )
)

(define-read-only (get-aqua-balance (staker principal))
  (ft-get-balance aqua-flow-token staker)
)

(define-read-only (get-yield-pool-info (pool-id uint))
  (map-get? yield-pools { pool-id: pool-id })
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (update-distribution-block)
  (var-set last-distribution-block block-height)
)

;; Public functions

;; Deposit STX and receive AquaFlow tokens
(define-public (deposit-stx (amount uint))
  (let (
    (staker tx-sender)
    (current-position (get-staker-position staker))
  )
    (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (>= amount (var-get minimum-deposit)) ERR-MINIMUM-STAKE)
    (asserts! (is-none current-position) ERR-ALREADY-STAKED)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount staker (as-contract tx-sender)))
    
    ;; Mint AquaFlow tokens (1:1 ratio)
    (try! (ft-mint? aqua-flow-token amount staker))
    
    ;; Update staker position info
    (map-set staker-positions
      { staker: staker }
      {
        deposit-amount: amount,
        deposit-block: block-height,
        last-harvest-block: block-height,
        aqua-tokens: amount
      }
    )
    
    ;; Update total deposited
    (var-set total-deposited (+ (var-get total-deposited) amount))
    
    (ok amount)
  )
)

;; Add more to existing deposit position
(define-public (increase-deposit (additional-amount uint))
  (let (
    (staker tx-sender)
    (current-position (unwrap! (get-staker-position staker) ERR-NOT-STAKED))
    (new-total (+ (get deposit-amount current-position) additional-amount))
  )
    (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (> additional-amount u0) ERR-INVALID-AMOUNT)
    
    ;; Harvest pending yield first
    (try! (harvest-yield))
    
    ;; Transfer additional STX
    (try! (stx-transfer? additional-amount staker (as-contract tx-sender)))
    
    ;; Mint additional AquaFlow tokens
    (try! (ft-mint? aqua-flow-token additional-amount staker))
    
    ;; Update position info
    (map-set staker-positions
      { staker: staker }
      {
        deposit-amount: new-total,
        deposit-block: (get deposit-block current-position),
        last-harvest-block: block-height,
        aqua-tokens: (+ (get aqua-tokens current-position) additional-amount)
      }
    )
    
    ;; Update total deposited
    (var-set total-deposited (+ (var-get total-deposited) additional-amount))
    
    (ok new-total)
  )
)

;; Harvest pending yield rewards
(define-public (harvest-yield)
  (let (
    (staker tx-sender)
    (position-info (unwrap! (get-staker-position staker) ERR-NOT-STAKED))
    (pending-yield (calculate-pending-yield staker))
  )
    (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (> pending-yield u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer yield as STX
    (try! (as-contract (stx-transfer? pending-yield tx-sender staker)))
    
    ;; Update last harvest block
    (map-set staker-positions
      { staker: staker }
      (merge position-info { last-harvest-block: block-height })
    )
    
    (update-distribution-block)
    (ok pending-yield)
  )
)

;; Withdraw with AquaFlow tokens (partial or full)
(define-public (withdraw-stx (aqua-token-amount uint))
  (let (
    (staker tx-sender)
    (position-info (unwrap! (get-staker-position staker) ERR-NOT-STAKED))
    (staker-aqua-balance (ft-get-balance aqua-flow-token staker))
  )
    (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (<= aqua-token-amount staker-aqua-balance) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> aqua-token-amount u0) ERR-INVALID-AMOUNT)
    
    ;; Harvest pending yield first
    (try! (harvest-yield))
    
    ;; Burn AquaFlow tokens
    (try! (ft-burn? aqua-flow-token aqua-token-amount staker))
    
    ;; Transfer STX back to staker
    (try! (as-contract (stx-transfer? aqua-token-amount tx-sender staker)))
    
    ;; Update or remove position info
    (let ((remaining-deposit (- (get deposit-amount position-info) aqua-token-amount)))
      (if (is-eq remaining-deposit u0)
        ;; Remove position completely
        (map-delete staker-positions { staker: staker })
        ;; Update with remaining deposit
        (map-set staker-positions
          { staker: staker }
          (merge position-info {
            deposit-amount: remaining-deposit,
            aqua-tokens: (- (get aqua-tokens position-info) aqua-token-amount)
          })
        )
      )
    )
    
    ;; Update total deposited
    (var-set total-deposited (- (var-get total-deposited) aqua-token-amount))
    
    (ok aqua-token-amount)
  )
)

;; Emergency withdrawal (forfeit yield rewards)
(define-public (emergency-withdraw)
  (let (
    (staker tx-sender)
    (position-info (unwrap! (get-staker-position staker) ERR-NOT-STAKED))
    (deposit-amount (get deposit-amount position-info))
    (aqua-tokens (get aqua-tokens position-info))
  )
    ;; Burn all AquaFlow tokens
    (try! (ft-burn? aqua-flow-token aqua-tokens staker))
    
    ;; Return original deposit
    (try! (as-contract (stx-transfer? deposit-amount tx-sender staker)))
    
    ;; Remove position info
    (map-delete staker-positions { staker: staker })
    
    ;; Update total deposited
    (var-set total-deposited (- (var-get total-deposited) deposit-amount))
    
    (ok deposit-amount)
  )
)

;; Admin functions
(define-public (set-yield-rate (new-rate uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (var-set yield-rate new-rate)
    (ok true)
  )
)

(define-public (set-minimum-deposit (new-minimum uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (var-set minimum-deposit new-minimum)
    (ok true)
  )
)

(define-public (pause-protocol)
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (var-set protocol-paused true)
    (ok true)
  )
)

(define-public (unpause-protocol)
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (var-set protocol-paused false)
    (ok true)
  )
)

;; Create a new yield pool
(define-public (create-yield-pool (pool-id uint) (multiplier uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-none (get-yield-pool-info pool-id)) ERR-ALREADY-STAKED)
    
    (map-set yield-pools
      { pool-id: pool-id }
      {
        pool-deposits: u0,
        multiplier: multiplier,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Initialize protocol
(define-public (initialize-protocol)
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (var-set last-distribution-block block-height)
    (ok true)
  )
)