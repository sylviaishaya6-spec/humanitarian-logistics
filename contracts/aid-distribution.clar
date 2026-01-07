;; Humanitarian Logistics Verification System
;; A blockchain solution for tracking and verifying aid distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-supply-not-found (err u101))
(define-constant err-beneficiary-not-found (err u102))
(define-constant err-distribution-not-found (err u103))
(define-constant err-insufficient-quantity (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-organization-not-found (err u107))
(define-constant err-expired-supply (err u108))
(define-constant err-invalid-input (err u109))
(define-constant err-not-verified (err u110))

;; Supply status constants
(define-constant status-pending u1)
(define-constant status-available u2)
(define-constant status-distributed u3)
(define-constant status-expired u4)

;; Supply category constants
(define-constant category-food u1)
(define-constant category-medical u2)
(define-constant category-shelter u3)
(define-constant category-water u4)
(define-constant category-clothing u5)

;; Data Variables
(define-data-var supply-counter uint u0)
(define-data-var beneficiary-counter uint u0)
(define-data-var distribution-counter uint u0)
(define-data-var organization-counter uint u0)
(define-data-var total-supplies-registered uint u0)
(define-data-var total-items-distributed uint u0)
(define-data-var total-beneficiaries-served uint u0)

;; Data Maps

;; Organizations map - tracks registered humanitarian organizations
(define-map organizations
  { org-id: uint }
  {
    name: (string-ascii 100),
    admin: principal,
    is-active: bool,
    registered-at: uint,
    distributions-completed: uint
  }
)

;; Organization members map - tracks authorized workers
(define-map organization-members
  { member: principal }
  {
    org-id: uint,
    role: (string-ascii 50),
    authorized: bool,
    joined-at: uint
  }
)

;; Supply registry - tracks all aid supplies
(define-map supplies
  { supply-id: uint }
  {
    name: (string-ascii 100),
    category: uint,
    quantity: uint,
    remaining-quantity: uint,
    unit: (string-ascii 20),
    org-id: uint,
    location: (string-ascii 100),
    status: uint,
    registered-at: uint,
    expiration-date: uint,
    batch-number: (string-ascii 50)
  }
)

;; Beneficiary registry - tracks aid recipients
(define-map beneficiaries
  { beneficiary-id: uint }
  {
    identifier: (string-ascii 100),
    need-category: uint,
    family-size: uint,
    location: (string-ascii 100),
    is-verified: bool,
    registered-by: principal,
    registered-at: uint,
    last-distribution: uint,
    total-received: uint
  }
)

;; Distribution records - immutable distribution events
(define-map distributions
  { distribution-id: uint }
  {
    supply-id: uint,
    beneficiary-id: uint,
    quantity: uint,
    distributed-by: principal,
    distributed-at: uint,
    verified: bool,
    verification-code: (string-ascii 64),
    notes: (string-ascii 200)
  }
)

;; Beneficiary distributions lookup - quick access to beneficiary history
(define-map beneficiary-distributions
  { beneficiary-id: uint, distribution-id: uint }
  { received: bool }
)

;; Supply distributions lookup - quick access to supply distribution history
(define-map supply-distributions
  { supply-id: uint, distribution-id: uint }
  { distributed: bool }
)

;; Read-only functions

;; Get supply details
(define-read-only (get-supply (supply-id uint))
  (ok (map-get? supplies { supply-id: supply-id }))
)

;; Get beneficiary details
(define-read-only (get-beneficiary (beneficiary-id uint))
  (ok (map-get? beneficiaries { beneficiary-id: beneficiary-id }))
)

;; Get distribution details
(define-read-only (get-distribution (distribution-id uint))
  (ok (map-get? distributions { distribution-id: distribution-id }))
)

;; Get organization details
(define-read-only (get-organization (org-id uint))
  (ok (map-get? organizations { org-id: org-id }))
)

;; Get member authorization
(define-read-only (get-member-info (member principal))
  (ok (map-get? organization-members { member: member }))
)

;; Check if member is authorized
(define-read-only (is-authorized-member (member principal))
  (match (map-get? organization-members { member: member })
    member-info (ok (get authorized member-info))
    (ok false)
  )
)

;; Get total supplies count
(define-read-only (get-total-supplies)
  (ok (var-get supply-counter))
)

;; Get total beneficiaries count
(define-read-only (get-total-beneficiaries)
  (ok (var-get beneficiary-counter))
)

;; Get total distributions count
(define-read-only (get-total-distributions)
  (ok (var-get distribution-counter))
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-supplies: (var-get total-supplies-registered),
    total-distributions: (var-get distribution-counter),
    total-items-distributed: (var-get total-items-distributed),
    total-beneficiaries-served: (var-get total-beneficiaries-served),
    total-organizations: (var-get organization-counter)
  })
)

;; Check if distribution exists for beneficiary
(define-read-only (check-beneficiary-distribution (beneficiary-id uint) (distribution-id uint))
  (ok (is-some (map-get? beneficiary-distributions 
    { beneficiary-id: beneficiary-id, distribution-id: distribution-id })))
)

;; Check if distribution exists for supply
(define-read-only (check-supply-distribution (supply-id uint) (distribution-id uint))
  (ok (is-some (map-get? supply-distributions 
    { supply-id: supply-id, distribution-id: distribution-id })))
)

;; Public functions

;; Register a new organization
(define-public (register-organization (name (string-ascii 100)))
  (let
    (
      (new-org-id (+ (var-get organization-counter) u1))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (map-set organizations
      { org-id: new-org-id }
      {
        name: name,
        admin: tx-sender,
        is-active: true,
        registered-at: burn-block-height,
        distributions-completed: u0
      }
    )
    (map-set organization-members
      { member: tx-sender }
      {
        org-id: new-org-id,
        role: "admin",
        authorized: true,
        joined-at: burn-block-height
      }
    )
    (var-set organization-counter new-org-id)
    (ok new-org-id)
  )
)

;; Add organization member
(define-public (add-organization-member (member principal) (role (string-ascii 50)))
  (let
    (
      (caller-info (unwrap! (map-get? organization-members { member: tx-sender }) err-not-authorized))
      (org-id (get org-id caller-info))
      (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-organization-not-found))
    )
    (asserts! (is-eq (get admin org-data) tx-sender) err-not-authorized)
    (asserts! (> (len role) u0) err-invalid-input)
    (map-set organization-members
      { member: member }
      {
        org-id: org-id,
        role: role,
        authorized: true,
        joined-at: burn-block-height
      }
    )
    (ok true)
  )
)

;; Register a new supply
(define-public (register-supply 
  (name (string-ascii 100))
  (category uint)
  (quantity uint)
  (unit (string-ascii 20))
  (location (string-ascii 100))
  (expiration-date uint)
  (batch-number (string-ascii 50))
)
  (let
    (
      (caller-info (unwrap! (map-get? organization-members { member: tx-sender }) err-not-authorized))
      (org-id (get org-id caller-info))
      (new-supply-id (+ (var-get supply-counter) u1))
    )
    (asserts! (get authorized caller-info) err-not-authorized)
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> quantity u0) err-invalid-input)
    (asserts! (>= category category-food) err-invalid-input)
    (asserts! (<= category category-clothing) err-invalid-input)
    (asserts! (> expiration-date burn-block-height) err-invalid-input)
    (map-set supplies
      { supply-id: new-supply-id }
      {
        name: name,
        category: category,
        quantity: quantity,
        remaining-quantity: quantity,
        unit: unit,
        org-id: org-id,
        location: location,
        status: status-available,
        registered-at: burn-block-height,
        expiration-date: expiration-date,
        batch-number: batch-number
      }
    )
    (var-set supply-counter new-supply-id)
    (var-set total-supplies-registered (+ (var-get total-supplies-registered) quantity))
    (ok new-supply-id)
  )
)

;; Register a beneficiary
(define-public (register-beneficiary
  (identifier (string-ascii 100))
  (need-category uint)
  (family-size uint)
  (location (string-ascii 100))
)
  (let
    (
      (caller-info (unwrap! (map-get? organization-members { member: tx-sender }) err-not-authorized))
      (new-beneficiary-id (+ (var-get beneficiary-counter) u1))
    )
    (asserts! (get authorized caller-info) err-not-authorized)
    (asserts! (> (len identifier) u0) err-invalid-input)
    (asserts! (>= need-category category-food) err-invalid-input)
    (asserts! (<= need-category category-clothing) err-invalid-input)
    (asserts! (> family-size u0) err-invalid-input)
    (map-set beneficiaries
      { beneficiary-id: new-beneficiary-id }
      {
        identifier: identifier,
        need-category: need-category,
        family-size: family-size,
        location: location,
        is-verified: true,
        registered-by: tx-sender,
        registered-at: burn-block-height,
        last-distribution: u0,
        total-received: u0
      }
    )
    (var-set beneficiary-counter new-beneficiary-id)
    (ok new-beneficiary-id)
  )
)

;; Record a distribution
(define-public (record-distribution
  (supply-id uint)
  (beneficiary-id uint)
  (quantity uint)
  (verification-code (string-ascii 64))
  (notes (string-ascii 200))
)
  (let
    (
      (caller-info (unwrap! (map-get? organization-members { member: tx-sender }) err-not-authorized))
      (supply-data (unwrap! (map-get? supplies { supply-id: supply-id }) err-supply-not-found))
      (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) err-beneficiary-not-found))
      (new-distribution-id (+ (var-get distribution-counter) u1))
      (new-remaining (- (get remaining-quantity supply-data) quantity))
      (new-status (if (is-eq new-remaining u0) status-distributed (get status supply-data)))
    )
    (asserts! (get authorized caller-info) err-not-authorized)
    (asserts! (get is-verified beneficiary-data) err-not-verified)
    (asserts! (>= (get remaining-quantity supply-data) quantity) err-insufficient-quantity)
    (asserts! (is-eq (get status supply-data) status-available) err-invalid-status)
    (asserts! (> quantity u0) err-invalid-input)
    (asserts! (<= burn-block-height (get expiration-date supply-data)) err-expired-supply)
    
    ;; Record distribution
    (map-set distributions
      { distribution-id: new-distribution-id }
      {
        supply-id: supply-id,
        beneficiary-id: beneficiary-id,
        quantity: quantity,
        distributed-by: tx-sender,
        distributed-at: burn-block-height,
        verified: false,
        verification-code: verification-code,
        notes: notes
      }
    )
    
    ;; Update supply
    (map-set supplies
      { supply-id: supply-id }
      (merge supply-data {
        remaining-quantity: new-remaining,
        status: new-status
      })
    )
    
    ;; Update beneficiary
    (map-set beneficiaries
      { beneficiary-id: beneficiary-id }
      (merge beneficiary-data {
        last-distribution: burn-block-height,
        total-received: (+ (get total-received beneficiary-data) quantity)
      })
    )
    
    ;; Create lookup entries
    (map-set beneficiary-distributions
      { beneficiary-id: beneficiary-id, distribution-id: new-distribution-id }
      { received: true }
    )
    (map-set supply-distributions
      { supply-id: supply-id, distribution-id: new-distribution-id }
      { distributed: true }
    )
    
    ;; Update organization stats
    (let
      (
        (org-id (get org-id caller-info))
        (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-organization-not-found))
      )
      (map-set organizations
        { org-id: org-id }
        (merge org-data {
          distributions-completed: (+ (get distributions-completed org-data) u1)
        })
      )
    )
    
    ;; Update global stats
    (var-set distribution-counter new-distribution-id)
    (var-set total-items-distributed (+ (var-get total-items-distributed) quantity))
    (var-set total-beneficiaries-served (+ (var-get total-beneficiaries-served) u1))
    
    (ok new-distribution-id)
  )
)

;; Verify a distribution
(define-public (verify-distribution (distribution-id uint) (verification-code (string-ascii 64)))
  (let
    (
      (distribution-data (unwrap! (map-get? distributions { distribution-id: distribution-id }) err-distribution-not-found))
    )
    (asserts! (is-eq (get verification-code distribution-data) verification-code) err-not-authorized)
    (map-set distributions
      { distribution-id: distribution-id }
      (merge distribution-data { verified: true })
    )
    (ok true)
  )
)

;; Update supply status
(define-public (update-supply-status (supply-id uint) (new-status uint))
  (let
    (
      (caller-info (unwrap! (map-get? organization-members { member: tx-sender }) err-not-authorized))
      (supply-data (unwrap! (map-get? supplies { supply-id: supply-id }) err-supply-not-found))
    )
    (asserts! (get authorized caller-info) err-not-authorized)
    (asserts! (is-eq (get org-id supply-data) (get org-id caller-info)) err-not-authorized)
    (asserts! (>= new-status status-pending) err-invalid-status)
    (asserts! (<= new-status status-expired) err-invalid-status)
    (map-set supplies
      { supply-id: supply-id }
      (merge supply-data { status: new-status })
    )
    (ok true)
  )
)

;; Deactivate organization
(define-public (deactivate-organization (org-id uint))
  (let
    (
      (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-organization-not-found))
    )
    (asserts! (is-eq (get admin org-data) tx-sender) err-not-authorized)
    (map-set organizations
      { org-id: org-id }
      (merge org-data { is-active: false })
    )
    (ok true)
  )
)

;; Remove organization member authorization
(define-public (revoke-member-authorization (member principal))
  (let
    (
      (caller-info (unwrap! (map-get? organization-members { member: tx-sender }) err-not-authorized))
      (member-info (unwrap! (map-get? organization-members { member: member }) err-not-authorized))
      (org-id (get org-id caller-info))
      (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-organization-not-found))
    )
    (asserts! (is-eq (get admin org-data) tx-sender) err-not-authorized)
    (asserts! (is-eq (get org-id member-info) org-id) err-not-authorized)
    (map-set organization-members
      { member: member }
      (merge member-info { authorized: false })
    )
    (ok true)
  )
)

;; title: aid-distribution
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

