;; VidFi - Decentralized Video Streaming Rewards Platform
;; A smart contract for direct creator compensation through streaming rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-duration (err u106))
(define-constant err-session-not-started (err u107))
(define-constant err-session-already-completed (err u108))
(define-constant err-video-inactive (err u109))
(define-constant err-invalid-rating (err u110))
(define-constant err-minimum-watch-time (err u111))

;; Platform configuration
(define-constant platform-fee-percentage u5) ;; 5% platform fee
(define-constant minimum-watch-time u30) ;; 30 seconds minimum

;; Data Variables
(define-data-var next-video-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var platform-earnings uint u0)
(define-data-var total-videos uint u0)
(define-data-var total-creators uint u0)
(define-data-var total-streaming-sessions uint u0)

;; Creator profile data structure
(define-map creators
  principal
  {
    username: (string-ascii 50),
    bio: (string-utf8 500),
    total-earnings: uint,
    video-count: uint,
    registered-at: uint,
    is-active: bool
  }
)

;; Video metadata structure
(define-map videos
  uint
  {
    creator: principal,
    title: (string-utf8 200),
    description: (string-utf8 1000),
    duration: uint,
    view-count: uint,
    total-rating: uint,
    rating-count: uint,
    category: (string-ascii 30),
    uploaded-at: uint,
    is-active: bool
  }
)

;; Streaming session tracking
(define-map streaming-sessions
  uint
  {
    viewer: principal,
    video-id: uint,
    watch-duration: uint,
    reward-amount: uint,
    started-at: uint,
    completed-at: uint,
    is-completed: bool
  }
)

;; Video ratings and reviews
(define-map video-ratings
  { video-id: uint, viewer: principal }
  {
    rating: uint,
    review: (optional (string-utf8 500)),
    rated-at: uint
  }
)

;; Creator earnings tracking
(define-map creator-pending-earnings
  principal
  uint
)

;; Video ownership verification
(define-map video-creator-lookup
  uint
  principal
)

;; User streaming history
(define-map user-session-history
  { viewer: principal, session-id: uint }
  bool
)

;; Read-only functions

(define-read-only (get-creator-profile (creator principal))
  (ok (map-get? creators creator))
)

(define-read-only (get-video-info (video-id uint))
  (ok (map-get? videos video-id))
)

(define-read-only (get-streaming-session (session-id uint))
  (ok (map-get? streaming-sessions session-id))
)

(define-read-only (get-video-rating (video-id uint) (viewer principal))
  (ok (map-get? video-ratings { video-id: video-id, viewer: viewer }))
)

(define-read-only (get-creator-earnings (creator principal))
  (ok (default-to u0 (map-get? creator-pending-earnings creator)))
)

(define-read-only (get-platform-stats)
  (ok {
    total-videos: (var-get total-videos),
    total-creators: (var-get total-creators),
    total-sessions: (var-get total-streaming-sessions),
    platform-earnings: (var-get platform-earnings)
  })
)

(define-read-only (get-video-average-rating (video-id uint))
  (match (map-get? videos video-id)
    video-data
      (if (> (get rating-count video-data) u0)
        (ok (/ (get total-rating video-data) (get rating-count video-data)))
        (ok u0)
      )
    (err err-not-found)
  )
)

(define-read-only (calculate-reward-amount (watch-duration uint) (video-duration uint) (base-reward uint))
  (let
    (
      (watch-percentage (/ (* watch-duration u100) video-duration))
      (adjusted-reward (/ (* base-reward watch-percentage) u100))
      (platform-fee (/ (* adjusted-reward platform-fee-percentage) u100))
      (creator-reward (- adjusted-reward platform-fee))
    )
    (ok { creator-reward: creator-reward, platform-fee: platform-fee })
  )
)

;; Public functions

(define-public (register-creator (username (string-ascii 50)) (bio (string-utf8 500)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? creators caller)) (err err-already-exists))
    (asserts! (> (len username) u0) (err err-invalid-input))
    
    (map-set creators caller {
      username: username,
      bio: bio,
      total-earnings: u0,
      video-count: u0,
      registered-at: stacks-block-height,
      is-active: true
    })
    
    (var-set total-creators (+ (var-get total-creators) u1))
    (ok true)
  )
)

(define-public (upload-video 
  (title (string-utf8 200))
  (description (string-utf8 1000))
  (duration uint)
  (category (string-ascii 30))
)
  (let
    (
      (caller tx-sender)
      (video-id (var-get next-video-id))
      (creator-data (unwrap! (map-get? creators caller) (err err-unauthorized)))
    )
    (asserts! (get is-active creator-data) (err err-unauthorized))
    (asserts! (> (len title) u0) (err err-invalid-input))
    (asserts! (> duration u0) (err err-invalid-duration))
    
    (map-set videos video-id {
      creator: caller,
      title: title,
      description: description,
      duration: duration,
      view-count: u0,
      total-rating: u0,
      rating-count: u0,
      category: category,
      uploaded-at: stacks-block-height,
      is-active: true
    })
    
    (map-set video-creator-lookup video-id caller)
    
    (map-set creators caller
      (merge creator-data { video-count: (+ (get video-count creator-data) u1) })
    )
    
    (var-set next-video-id (+ video-id u1))
    (var-set total-videos (+ (var-get total-videos) u1))
    
    (ok video-id)
  )
)

(define-public (start-streaming-session (video-id uint))
  (let
    (
      (caller tx-sender)
      (session-id (var-get next-session-id))
      (video-data (unwrap! (map-get? videos video-id) (err err-not-found)))
    )
    (asserts! (get is-active video-data) (err err-video-inactive))
    
    (map-set streaming-sessions session-id {
      viewer: caller,
      video-id: video-id,
      watch-duration: u0,
      reward-amount: u0,
      started-at: stacks-block-height,
      completed-at: u0,
      is-completed: false
    })
    
    (map-set user-session-history { viewer: caller, session-id: session-id } true)
    
    (map-set videos video-id
      (merge video-data { view-count: (+ (get view-count video-data) u1) })
    )
    
    (var-set next-session-id (+ session-id u1))
    (var-set total-streaming-sessions (+ (var-get total-streaming-sessions) u1))
    
    (ok session-id)
  )
)

(define-public (complete-streaming-session (session-id uint) (watch-duration uint))
  (let
    (
      (caller tx-sender)
      (session-data (unwrap! (map-get? streaming-sessions session-id) (err err-not-found)))
      (video-data (unwrap! (map-get? videos (get video-id session-data)) (err err-not-found)))
      (creator (get creator video-data))
      (creator-data (unwrap! (map-get? creators creator) (err err-not-found)))
    )
    (asserts! (is-eq caller (get viewer session-data)) (err err-unauthorized))
    (asserts! (not (get is-completed session-data)) (err err-session-already-completed))
    (asserts! (>= watch-duration minimum-watch-time) (err err-minimum-watch-time))
    (asserts! (<= watch-duration (get duration video-data)) (err err-invalid-duration))
    
    (map-set streaming-sessions session-id
      (merge session-data {
        watch-duration: watch-duration,
        completed-at: stacks-block-height,
        is-completed: true
      })
    )
    
    (ok true)
  )
)

(define-public (reward-creator (session-id uint) (amount uint))
  (let
    (
      (caller tx-sender)
      (session-data (unwrap! (map-get? streaming-sessions session-id) (err err-not-found)))
      (video-data (unwrap! (map-get? videos (get video-id session-data)) (err err-not-found)))
      (creator (get creator video-data))
      (reward-calc (unwrap! (calculate-reward-amount 
        (get watch-duration session-data)
        (get duration video-data)
        amount
      ) (err err-invalid-input)))
      (creator-reward (get creator-reward reward-calc))
      (platform-fee (get platform-fee reward-calc))
    )
    (asserts! (is-eq caller (get viewer session-data)) (err err-unauthorized))
    (asserts! (get is-completed session-data) (err err-session-not-started))
    (asserts! (> amount u0) (err err-invalid-input))
    
    (unwrap-panic (stx-transfer? creator-reward caller creator))
    (unwrap-panic (stx-transfer? platform-fee caller contract-owner))
    
    (map-set streaming-sessions session-id
      (merge session-data { reward-amount: creator-reward })
    )
    
    (map-set creator-pending-earnings creator
      (+ (default-to u0 (map-get? creator-pending-earnings creator)) creator-reward)
    )
    
    (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
    
    (ok true)
  )
)

(define-public (rate-video (video-id uint) (rating uint) (review (optional (string-utf8 500))))
  (let
    (
      (caller tx-sender)
      (video-data (unwrap! (map-get? videos video-id) (err err-not-found)))
    )
    (asserts! (and (>= rating u1) (<= rating u5)) (err err-invalid-rating))
    (asserts! (get is-active video-data) (err err-video-inactive))
    
    (match (map-get? video-ratings { video-id: video-id, viewer: caller })
      existing-rating
        (let
          (
            (old-rating (get rating existing-rating))
            (new-total (+ (- (get total-rating video-data) old-rating) rating))
          )
          (map-set videos video-id
            (merge video-data { total-rating: new-total })
          )
        )
      (map-set videos video-id
        (merge video-data {
          total-rating: (+ (get total-rating video-data) rating),
          rating-count: (+ (get rating-count video-data) u1)
        })
      )
    )
    
    (map-set video-ratings { video-id: video-id, viewer: caller } {
      rating: rating,
      review: review,
      rated-at: stacks-block-height
    })
    
    (ok true)
  )
)

(define-public (claim-creator-earnings)
  (let
    (
      (caller tx-sender)
      (earnings (default-to u0 (map-get? creator-pending-earnings caller)))
      (creator-data (unwrap! (map-get? creators caller) (err err-unauthorized)))
    )
    (asserts! (> earnings u0) (err err-insufficient-funds))
    
    (map-set creators caller
      (merge creator-data { total-earnings: (+ (get total-earnings creator-data) earnings) })
    )
    
    (map-set creator-pending-earnings caller u0)
    
    (ok earnings)
  )
)

(define-public (update-video-info 
  (video-id uint)
  (title (string-utf8 200))
  (description (string-utf8 1000))
  (category (string-ascii 30))
)
  (let
    (
      (caller tx-sender)
      (video-data (unwrap! (map-get? videos video-id) (err err-not-found)))
    )
    (asserts! (is-eq caller (get creator video-data)) (err err-unauthorized))
    (asserts! (> (len title) u0) (err err-invalid-input))
    
    (map-set videos video-id
      (merge video-data {
        title: title,
        description: description,
        category: category
      })
    )
    
    (ok true)
  )
)

(define-public (deactivate-video (video-id uint))
  (let
    (
      (caller tx-sender)
      (video-data (unwrap! (map-get? videos video-id) (err err-not-found)))
    )
    (asserts! (is-eq caller (get creator video-data)) (err err-unauthorized))
    
    (map-set videos video-id
      (merge video-data { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (update-creator-profile (username (string-ascii 50)) (bio (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (creator-data (unwrap! (map-get? creators caller) (err err-unauthorized)))
    )
    (asserts! (> (len username) u0) (err err-invalid-input))
    
    (map-set creators caller
      (merge creator-data {
        username: username,
        bio: bio
      })
    )
    
    (ok true)
  )
)

(define-public (deactivate-creator-account)
  (let
    (
      (caller tx-sender)
      (creator-data (unwrap! (map-get? creators caller) (err err-unauthorized)))
    )
    (map-set creators caller
      (merge creator-data { is-active: false })
    )
    
    (ok true)
  )
)

;; title: vidfi-streaming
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

