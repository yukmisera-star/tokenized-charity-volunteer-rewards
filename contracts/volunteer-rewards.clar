;; Tokenized Charity Volunteer Rewards Contract
;; A decentralized system for rewarding volunteers with redeemable tokens based on service hours

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-not-authorized (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-not-verified (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-invalid-hours (err u109))
(define-constant err-redemption-unavailable (err u110))

;; Data Variables
(define-data-var token-rate uint u10) ;; 10 tokens per hour
(define-data-var contract-paused bool false)
(define-data-var total-organizations uint u0)
(define-data-var total-volunteers uint u0)
(define-data-var total-hours-logged uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var next-log-id uint u1)
(define-data-var next-redemption-id uint u1)
(define-data-var contract-initialized bool false)

;; Data Maps
(define-map organizations
  { org-id: uint }
  {
    name: (string-ascii 100),
    admin: principal,
    verified: bool,
    total-hours-verified: uint,
    registration-date: uint,
    active: bool
  }
)

(define-map organization-admins
  { admin: principal }
  { org-id: uint }
)

(define-map volunteers
  { volunteer: principal }
  {
    registration-date: uint,
    total-hours: uint,
    total-tokens-earned: uint,
    total-tokens-spent: uint,
    total-redemptions: uint,
    active: bool
  }
)

(define-map volunteer-hour-logs
  { log-id: uint }
  {
    volunteer: principal,
    org-id: uint,
    hours: uint,
    verified: bool,
    verification-date: uint,
    submission-date: uint,
    description: (string-ascii 200)
  }
)

(define-map volunteer-logs-by-org
  { volunteer: principal, org-id: uint }
  { total-hours: uint, log-count: uint }
)

(define-map redemption-options
  { redemption-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 200),
    token-cost: uint,
    available-quantity: uint,
    total-redeemed: uint,
    org-id: uint,
    active: bool,
    creation-date: uint
  }
)

(define-map volunteer-redemptions
  { volunteer: principal, redemption-id: uint }
  { quantity: uint, last-redemption-date: uint }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (check-contract-active)
  (not (var-get contract-paused))
)

;; Read-only Functions
(define-read-only (get-contract-info)
  {
    token-rate: (var-get token-rate),
    paused: (var-get contract-paused),
    total-organizations: (var-get total-organizations),
    total-volunteers: (var-get total-volunteers),
    total-hours-logged: (var-get total-hours-logged),
    total-tokens-distributed: (var-get total-tokens-distributed),
    initialized: (var-get contract-initialized)
  }
)

(define-read-only (get-organization (org-id uint))
  (map-get? organizations { org-id: org-id })
)

(define-read-only (get-volunteer-info (volunteer principal))
  (map-get? volunteers { volunteer: volunteer })
)

(define-read-only (get-volunteer-balance (volunteer principal))
  (match (map-get? volunteers { volunteer: volunteer })
    volunteer-data
      (ok (- (get total-tokens-earned volunteer-data) (get total-tokens-spent volunteer-data)))
    (err err-not-found)
  )
)

(define-read-only (get-hour-log (log-id uint))
  (map-get? volunteer-hour-logs { log-id: log-id })
)

(define-read-only (get-volunteer-org-stats (volunteer principal) (org-id uint))
  (map-get? volunteer-logs-by-org { volunteer: volunteer, org-id: org-id })
)

(define-read-only (get-redemption-option (redemption-id uint))
  (map-get? redemption-options { redemption-id: redemption-id })
)

(define-read-only (get-volunteer-redemption-history (volunteer principal) (redemption-id uint))
  (map-get? volunteer-redemptions { volunteer: volunteer, redemption-id: redemption-id })
)

(define-read-only (get-organization-by-admin (admin principal))
  (map-get? organization-admins { admin: admin })
)

(define-read-only (calculate-tokens-for-hours (hours uint))
  (ok (* hours (var-get token-rate)))
)

;; Public Functions
(define-public (initialize-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-exists)
    (var-set contract-initialized true)
    (ok true)
  )
)

(define-public (register-organization (name (string-ascii 100)))
  (let
    (
      (new-org-id (+ (var-get total-organizations) u1))
    )
    (asserts! (check-contract-active) err-contract-paused)
    (asserts! (is-none (map-get? organization-admins { admin: tx-sender })) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-amount)
    
    (map-set organizations
      { org-id: new-org-id }
      {
        name: name,
        admin: tx-sender,
        verified: true,
        total-hours-verified: u0,
        registration-date: stacks-block-height,
        active: true
      }
    )
    
    (map-set organization-admins
      { admin: tx-sender }
      { org-id: new-org-id }
    )
    
    (var-set total-organizations new-org-id)
    (ok new-org-id)
  )
)

(define-public (register-volunteer)
  (begin
    (asserts! (check-contract-active) err-contract-paused)
    (asserts! (is-none (map-get? volunteers { volunteer: tx-sender })) err-already-exists)
    
    (map-set volunteers
      { volunteer: tx-sender }
      {
        registration-date: stacks-block-height,
        total-hours: u0,
        total-tokens-earned: u0,
        total-tokens-spent: u0,
        total-redemptions: u0,
        active: true
      }
    )
    
    (var-set total-volunteers (+ (var-get total-volunteers) u1))
    (ok true)
  )
)

(define-public (log-volunteer-hours (org-id uint) (hours uint) (description (string-ascii 200)))
  (let
    (
      (log-id (var-get next-log-id))
    )
    (asserts! (check-contract-active) err-contract-paused)
    (asserts! (is-some (map-get? volunteers { volunteer: tx-sender })) err-not-found)
    (asserts! (is-some (map-get? organizations { org-id: org-id })) err-not-found)
    (asserts! (and (> hours u0) (<= hours u24)) err-invalid-hours)
    
    (map-set volunteer-hour-logs
      { log-id: log-id }
      {
        volunteer: tx-sender,
        org-id: org-id,
        hours: hours,
        verified: false,
        verification-date: u0,
        submission-date: stacks-block-height,
        description: description
      }
    )
    
    (var-set next-log-id (+ log-id u1))
    (ok log-id)
  )
)

(define-public (verify-volunteer-hours (log-id uint))
  (let
    (
      (log-data (unwrap! (map-get? volunteer-hour-logs { log-id: log-id }) err-not-found))
      (org-admin-data (unwrap! (map-get? organization-admins { admin: tx-sender }) err-not-authorized))
      (org-id (get org-id org-admin-data))
      (volunteer (get volunteer log-data))
      (hours (get hours log-data))
      (tokens-to-award (* hours (var-get token-rate)))
      (volunteer-data (unwrap! (map-get? volunteers { volunteer: volunteer }) err-not-found))
      (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
    )
    (asserts! (check-contract-active) err-contract-paused)
    (asserts! (is-eq (get org-id log-data) org-id) err-not-authorized)
    (asserts! (not (get verified log-data)) err-already-verified)
    
    ;; Update hour log
    (map-set volunteer-hour-logs
      { log-id: log-id }
      (merge log-data { verified: true, verification-date: stacks-block-height })
    )
    
    ;; Update volunteer stats
    (map-set volunteers
      { volunteer: volunteer }
      {
        registration-date: (get registration-date volunteer-data),
        total-hours: (+ (get total-hours volunteer-data) hours),
        total-tokens-earned: (+ (get total-tokens-earned volunteer-data) tokens-to-award),
        total-tokens-spent: (get total-tokens-spent volunteer-data),
        total-redemptions: (get total-redemptions volunteer-data),
        active: (get active volunteer-data)
      }
    )
    
    ;; Update organization stats
    (map-set organizations
      { org-id: org-id }
      (merge org-data { total-hours-verified: (+ (get total-hours-verified org-data) hours) })
    )
    
    ;; Update volunteer-org relationship
    (match (map-get? volunteer-logs-by-org { volunteer: volunteer, org-id: org-id })
      existing-data
        (map-set volunteer-logs-by-org
          { volunteer: volunteer, org-id: org-id }
          {
            total-hours: (+ (get total-hours existing-data) hours),
            log-count: (+ (get log-count existing-data) u1)
          }
        )
      (map-set volunteer-logs-by-org
        { volunteer: volunteer, org-id: org-id }
        { total-hours: hours, log-count: u1 }
      )
    )
    
    ;; Update contract totals
    (var-set total-hours-logged (+ (var-get total-hours-logged) hours))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) tokens-to-award))
    
    (ok tokens-to-award)
  )
)

(define-public (create-redemption-option (name (string-ascii 100)) (description (string-ascii 200)) (token-cost uint) (quantity uint))
  (let
    (
      (redemption-id (var-get next-redemption-id))
      (org-admin-data (unwrap! (map-get? organization-admins { admin: tx-sender }) err-not-authorized))
      (org-id (get org-id org-admin-data))
    )
    (asserts! (check-contract-active) err-contract-paused)
    (asserts! (> token-cost u0) err-invalid-amount)
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> (len name) u0) err-invalid-amount)
    
    (map-set redemption-options
      { redemption-id: redemption-id }
      {
        name: name,
        description: description,
        token-cost: token-cost,
        available-quantity: quantity,
        total-redeemed: u0,
        org-id: org-id,
        active: true,
        creation-date: stacks-block-height
      }
    )
    
    (var-set next-redemption-id (+ redemption-id u1))
    (ok redemption-id)
  )
)

(define-public (redeem-tokens (redemption-id uint) (quantity uint))
  (let
    (
      (redemption-data (unwrap! (map-get? redemption-options { redemption-id: redemption-id }) err-not-found))
      (volunteer-data (unwrap! (map-get? volunteers { volunteer: tx-sender }) err-not-found))
      (total-cost (* (get token-cost redemption-data) quantity))
      (current-balance (- (get total-tokens-earned volunteer-data) (get total-tokens-spent volunteer-data)))
    )
    (asserts! (check-contract-active) err-contract-paused)
    (asserts! (get active redemption-data) err-redemption-unavailable)
    (asserts! (>= (get available-quantity redemption-data) quantity) err-redemption-unavailable)
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (>= current-balance total-cost) err-insufficient-balance)
    
    ;; Update redemption option
    (map-set redemption-options
      { redemption-id: redemption-id }
      (merge redemption-data
        {
          available-quantity: (- (get available-quantity redemption-data) quantity),
          total-redeemed: (+ (get total-redeemed redemption-data) quantity)
        }
      )
    )
    
    ;; Update volunteer data
    (map-set volunteers
      { volunteer: tx-sender }
      (merge volunteer-data
        {
          total-tokens-spent: (+ (get total-tokens-spent volunteer-data) total-cost),
          total-redemptions: (+ (get total-redemptions volunteer-data) quantity)
        }
      )
    )
    
    ;; Update volunteer redemption history
    (match (map-get? volunteer-redemptions { volunteer: tx-sender, redemption-id: redemption-id })
      existing-redemption
        (map-set volunteer-redemptions
          { volunteer: tx-sender, redemption-id: redemption-id }
          {
            quantity: (+ (get quantity existing-redemption) quantity),
            last-redemption-date: stacks-block-height
          }
        )
      (map-set volunteer-redemptions
        { volunteer: tx-sender, redemption-id: redemption-id }
        { quantity: quantity, last-redemption-date: stacks-block-height }
      )
    )
    
    (ok total-cost)
  )
)

(define-public (update-token-rate (new-rate uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-amount)
    (var-set token-rate new-rate)
    (ok true)
  )
)

(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok true)
  )
)

(define-public (deactivate-organization (org-id uint))
  (let
    (
      (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set organizations
      { org-id: org-id }
      (merge org-data { active: false })
    )
    (ok true)
  )
)

(define-public (deactivate-redemption (redemption-id uint))
  (let
    (
      (redemption-data (unwrap! (map-get? redemption-options { redemption-id: redemption-id }) err-not-found))
      (org-admin-data (unwrap! (map-get? organization-admins { admin: tx-sender }) err-not-authorized))
      (org-id (get org-id org-admin-data))
    )
    (asserts! (is-eq (get org-id redemption-data) org-id) err-not-authorized)
    (map-set redemption-options
      { redemption-id: redemption-id }
      (merge redemption-data { active: false })
    )
    (ok true)
  )
)

;; title: volunteer-rewards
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

