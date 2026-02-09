;; title: job-referral-core
;; version: 1.0.0
;; summary: Crypto-powered job referral and verification platform
;; description: A decentralized platform where referrals are rewarded only after hires are verified on-chain

;; ============================================
;; Constants
;; ============================================

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-job (err u102))
(define-constant err-invalid-referral (err u103))
(define-constant err-job-closed (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-not-found (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-already-verified (err u109))
(define-constant err-max-hires-reached (err u110))
(define-constant err-invalid-status (err u111))
(define-constant err-duplicate-referral (err u112))
(define-constant err-transfer-failed (err u113))
(define-constant err-invalid-parameters (err u114))

;; Platform fee percentage (2%)
(define-constant platform-fee-percent u2)
(define-constant platform-fee-denominator u100)

;; Job status codes
(define-constant job-status-active u1)
(define-constant job-status-paused u2)
(define-constant job-status-closed u3)

;; Referral status codes
(define-constant referral-status-pending u1)
(define-constant referral-status-hired u2)
(define-constant referral-status-rejected u3)
(define-constant referral-status-withdrawn u4)

;; ============================================
;; Data Variables
;; ============================================

(define-data-var job-id-nonce uint u0)
(define-data-var referral-id-nonce uint u0)
(define-data-var platform-treasury principal contract-owner)
(define-data-var total-platform-fees uint u0)
(define-data-var min-reward-amount uint u1000000) ;; 1 STX minimum

;; ============================================
;; Data Maps
;; ============================================

;; Job postings
(define-map jobs
  { job-id: uint }
  {
    company: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    reward-per-hire: uint,
    total-reward-pool: uint,
    remaining-pool: uint,
    max-hires: uint,
    current-hires: uint,
    status: uint,
    created-at: uint,
    closed-at: (optional uint)
  }
)

;; Referral submissions
(define-map referrals
  { referral-id: uint }
  {
    job-id: uint,
    referrer: principal,
    candidate: principal,
    candidate-info: (string-ascii 200),
    status: uint,
    submitted-at: uint,
    verified-at: (optional uint),
    reward-paid: uint
  }
)

;; Track referrals by job and candidate to prevent duplicates
(define-map job-candidate-referrals
  { job-id: uint, candidate: principal }
  { referral-id: uint, referrer: principal }
)

;; Company profiles
(define-map companies
  { company: principal }
  {
    name: (string-ascii 50),
    registered-at: uint,
    total-jobs-posted: uint,
    total-hires-made: uint,
    total-rewards-paid: uint,
    is-active: bool
  }
)

;; Referrer profiles
(define-map referrers
  { referrer: principal }
  {
    name: (string-ascii 50),
    registered-at: uint,
    total-referrals: uint,
    successful-referrals: uint,
    total-rewards-earned: uint,
    is-active: bool
  }
)

;; Track job IDs by company
(define-map company-jobs
  { company: principal, index: uint }
  { job-id: uint }
)

(define-map company-job-count
  { company: principal }
  { count: uint }
)

;; Track referral IDs by referrer
(define-map referrer-referrals
  { referrer: principal, index: uint }
  { referral-id: uint }
)

(define-map referrer-referral-count
  { referrer: principal }
  { count: uint }
)

;; ============================================
;; Private Functions
;; ============================================

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-percent) platform-fee-denominator)
)

(define-private (calculate-net-reward (gross-amount uint))
  (let
    (
      (fee (calculate-platform-fee gross-amount))
    )
    (- gross-amount fee)
  )
)

;; ============================================
;; Read-Only Functions
;; ============================================

(define-read-only (get-job (job-id uint))
  (map-get? jobs { job-id: job-id })
)

(define-read-only (get-referral (referral-id uint))
  (map-get? referrals { referral-id: referral-id })
)

(define-read-only (get-company-profile (company principal))
  (map-get? companies { company: company })
)

(define-read-only (get-referrer-profile (referrer principal))
  (map-get? referrers { referrer: referrer })
)

(define-read-only (get-job-candidate-referral (job-id uint) (candidate principal))
  (map-get? job-candidate-referrals { job-id: job-id, candidate: candidate })
)

(define-read-only (get-platform-stats)
  {
    total-jobs: (var-get job-id-nonce),
    total-referrals: (var-get referral-id-nonce),
    total-fees-collected: (var-get total-platform-fees),
    platform-treasury: (var-get platform-treasury),
    min-reward: (var-get min-reward-amount)
  }
)

(define-read-only (calculate-reward-preview (reward-amount uint))
  {
    gross-reward: reward-amount,
    platform-fee: (calculate-platform-fee reward-amount),
    net-reward: (calculate-net-reward reward-amount)
  }
)

(define-read-only (get-company-job (company principal) (index uint))
  (map-get? company-jobs { company: company, index: index })
)

(define-read-only (get-company-job-count (company principal))
  (default-to { count: u0 } (map-get? company-job-count { company: company }))
)

(define-read-only (get-referrer-referral (referrer principal) (index uint))
  (map-get? referrer-referrals { referrer: referrer, index: index })
)

(define-read-only (get-referrer-referral-count (referrer principal))
  (default-to { count: u0 } (map-get? referrer-referral-count { referrer: referrer }))
)

;; ============================================
;; Public Functions - Registration
;; ============================================

(define-public (register-company (company-name (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? companies { company: caller })) err-already-exists)
    (ok (map-set companies
      { company: caller }
      {
        name: company-name,
        registered-at: burn-block-height,
        total-jobs-posted: u0,
        total-hires-made: u0,
        total-rewards-paid: u0,
        is-active: true
      }
    ))
  )
)

(define-public (register-referrer (referrer-name (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? referrers { referrer: caller })) err-already-exists)
    (ok (map-set referrers
      { referrer: caller }
      {
        name: referrer-name,
        registered-at: burn-block-height,
        total-referrals: u0,
        successful-referrals: u0,
        total-rewards-earned: u0,
        is-active: true
      }
    ))
  )
)

;; ============================================
;; Public Functions - Job Management
;; ============================================

(define-public (create-job 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (reward-per-hire uint)
  (max-hires uint)
  (total-pool uint))
  (let
    (
      (caller tx-sender)
      (new-job-id (+ (var-get job-id-nonce) u1))
      (company-profile (unwrap! (map-get? companies { company: caller }) err-not-authorized))
      (job-count (get count (get-company-job-count caller)))
    )
    ;; Validate inputs
    (asserts! (>= reward-per-hire (var-get min-reward-amount)) err-invalid-amount)
    (asserts! (> max-hires u0) err-invalid-parameters)
    (asserts! (>= total-pool (* reward-per-hire max-hires)) err-insufficient-funds)
    (asserts! (get is-active company-profile) err-not-authorized)
    
    ;; Transfer funds to contract for escrow
    (try! (stx-transfer? total-pool caller (as-contract tx-sender)))
    
    ;; Create job
    (map-set jobs
      { job-id: new-job-id }
      {
        company: caller,
        title: title,
        description: description,
        reward-per-hire: reward-per-hire,
        total-reward-pool: total-pool,
        remaining-pool: total-pool,
        max-hires: max-hires,
        current-hires: u0,
        status: job-status-active,
        created-at: burn-block-height,
        closed-at: none
      }
    )
    
    ;; Update company stats
    (map-set companies
      { company: caller }
      (merge company-profile { total-jobs-posted: (+ (get total-jobs-posted company-profile) u1) })
    )
    
    ;; Track job for company
    (map-set company-jobs
      { company: caller, index: job-count }
      { job-id: new-job-id }
    )
    (map-set company-job-count
      { company: caller }
      { count: (+ job-count u1) }
    )
    
    ;; Increment job nonce
    (var-set job-id-nonce new-job-id)
    (ok new-job-id)
  )
)

(define-public (pause-job (job-id uint))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-invalid-job))
    )
    (asserts! (is-eq caller (get company job)) err-not-authorized)
    (asserts! (is-eq (get status job) job-status-active) err-invalid-status)
    
    (ok (map-set jobs
      { job-id: job-id }
      (merge job { status: job-status-paused })
    ))
  )
)

(define-public (resume-job (job-id uint))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-invalid-job))
    )
    (asserts! (is-eq caller (get company job)) err-not-authorized)
    (asserts! (is-eq (get status job) job-status-paused) err-invalid-status)
    
    (ok (map-set jobs
      { job-id: job-id }
      (merge job { status: job-status-active })
    ))
  )
)

(define-public (close-job (job-id uint))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-invalid-job))
      (remaining (get remaining-pool job))
    )
    (asserts! (is-eq caller (get company job)) err-not-authorized)
    (asserts! (not (is-eq (get status job) job-status-closed)) err-job-closed)
    
    ;; Return remaining funds to company
    (if (> remaining u0)
      (try! (as-contract (stx-transfer? remaining tx-sender caller)))
      true
    )
    
    ;; Close job
    (ok (map-set jobs
      { job-id: job-id }
      (merge job {
        status: job-status-closed,
        closed-at: (some burn-block-height),
        remaining-pool: u0
      })
    ))
  )
)

;; ============================================
;; Public Functions - Referral Management
;; ============================================

(define-public (submit-referral
  (job-id uint)
  (candidate principal)
  (candidate-info (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-invalid-job))
      (referrer-profile (unwrap! (map-get? referrers { referrer: caller }) err-not-authorized))
      (new-referral-id (+ (var-get referral-id-nonce) u1))
      (referral-count (get count (get-referrer-referral-count caller)))
    )
    ;; Validate job is active
    (asserts! (is-eq (get status job) job-status-active) err-job-closed)
    (asserts! (< (get current-hires job) (get max-hires job)) err-max-hires-reached)
    (asserts! (get is-active referrer-profile) err-not-authorized)
    
    ;; Check for duplicate referral
    (asserts! (is-none (get-job-candidate-referral job-id candidate)) err-duplicate-referral)
    
    ;; Create referral
    (map-set referrals
      { referral-id: new-referral-id }
      {
        job-id: job-id,
        referrer: caller,
        candidate: candidate,
        candidate-info: candidate-info,
        status: referral-status-pending,
        submitted-at: burn-block-height,
        verified-at: none,
        reward-paid: u0
      }
    )
    
    ;; Track job-candidate combination
    (map-set job-candidate-referrals
      { job-id: job-id, candidate: candidate }
      { referral-id: new-referral-id, referrer: caller }
    )
    
    ;; Update referrer stats
    (map-set referrers
      { referrer: caller }
      (merge referrer-profile { total-referrals: (+ (get total-referrals referrer-profile) u1) })
    )
    
    ;; Track referral for referrer
    (map-set referrer-referrals
      { referrer: caller, index: referral-count }
      { referral-id: new-referral-id }
    )
    (map-set referrer-referral-count
      { referrer: caller }
      { count: (+ referral-count u1) }
    )
    
    ;; Increment referral nonce
    (var-set referral-id-nonce new-referral-id)
    (ok new-referral-id)
  )
)

;; ============================================
;; Public Functions - Verification & Rewards
;; ============================================

(define-public (verify-hire (referral-id uint))
  (let
    (
      (caller tx-sender)
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-invalid-referral))
      (job (unwrap! (map-get? jobs { job-id: (get job-id referral) }) err-invalid-job))
      (reward-amount (get reward-per-hire job))
      (platform-fee (calculate-platform-fee reward-amount))
      (net-reward (calculate-net-reward reward-amount))
      (referrer (get referrer referral))
      (company-profile (unwrap! (map-get? companies { company: caller }) err-not-authorized))
      (referrer-profile (unwrap! (map-get? referrers { referrer: referrer }) err-not-found))
    )
    ;; Validate authorization and status
    (asserts! (is-eq caller (get company job)) err-not-authorized)
    (asserts! (is-eq (get status referral) referral-status-pending) err-already-verified)
    (asserts! (>= (get remaining-pool job) reward-amount) err-insufficient-funds)
    (asserts! (< (get current-hires job) (get max-hires job)) err-max-hires-reached)
    
    ;; Transfer net reward to referrer
    (try! (as-contract (stx-transfer? net-reward tx-sender referrer)))
    
    ;; Transfer platform fee to treasury
    (try! (as-contract (stx-transfer? platform-fee tx-sender (var-get platform-treasury))))
    
    ;; Update referral status
    (map-set referrals
      { referral-id: referral-id }
      (merge referral {
        status: referral-status-hired,
        verified-at: (some burn-block-height),
        reward-paid: net-reward
      })
    )
    
    ;; Update job
    (map-set jobs
      { job-id: (get job-id referral) }
      (merge job {
        remaining-pool: (- (get remaining-pool job) reward-amount),
        current-hires: (+ (get current-hires job) u1)
      })
    )
    
    ;; Update company stats
    (map-set companies
      { company: caller }
      (merge company-profile {
        total-hires-made: (+ (get total-hires-made company-profile) u1),
        total-rewards-paid: (+ (get total-rewards-paid company-profile) reward-amount)
      })
    )
    
    ;; Update referrer stats
    (map-set referrers
      { referrer: referrer }
      (merge referrer-profile {
        successful-referrals: (+ (get successful-referrals referrer-profile) u1),
        total-rewards-earned: (+ (get total-rewards-earned referrer-profile) net-reward)
      })
    )
    
    ;; Update platform fees
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    (ok net-reward)
  )
)

(define-public (record-failed-hire (referral-id uint))
  (let
    (
      (caller tx-sender)
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-invalid-referral))
      (job (unwrap! (map-get? jobs { job-id: (get job-id referral) }) err-invalid-job))
    )
    ;; Validate authorization and status
    (asserts! (is-eq caller (get company job)) err-not-authorized)
    (asserts! (is-eq (get status referral) referral-status-pending) err-already-verified)
    
    ;; Update referral status
    (ok (map-set referrals
      { referral-id: referral-id }
      (merge referral {
        status: referral-status-rejected,
        verified-at: (some burn-block-height)
      })
    ))
  )
)

;; ============================================
;; Admin Functions
;; ============================================

(define-public (set-platform-treasury (new-treasury principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set platform-treasury new-treasury))
  )
)

(define-public (set-min-reward-amount (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set min-reward-amount new-min))
  )
)

(define-public (withdraw-platform-fees)
  (let
    (
      (fees (var-get total-platform-fees))
      (treasury (var-get platform-treasury))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> fees u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? fees tx-sender treasury)))
    (var-set total-platform-fees u0)
    (ok fees)
  )
)

