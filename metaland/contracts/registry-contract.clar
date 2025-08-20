;; Metaverse Land Registry Contract
;; Tokenized virtual land plots with ownership, trading, and development features

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-owned (err u103))
(define-constant err-not-for-sale (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-coordinates (err u106))
(define-constant err-invalid-price (err u107))

;; Data Variables
(define-data-var world-size-x uint u1000) ;; 1000x1000 world grid
(define-data-var world-size-y uint u1000)
(define-data-var base-land-price uint u1000000) ;; 1 STX base price
(define-data-var marketplace-fee uint u250) ;; 2.5% marketplace fee (250/10000)

;; Land plot structure
(define-map land-plots 
  {x: uint, y: uint} 
  {
    owner: principal,
    price: uint,
    for-sale: bool,
    last-sale-price: uint,
    development-level: uint, ;; 0-10 development scale
    resource-value: uint,
    purchase-block: uint
  }
)

;; Land ownership tracking
(define-map owner-plots 
  principal 
  {
    total-plots: uint,
    total-value: uint,
    first-purchase-block: uint
  }
)

;; Sale history tracking
(define-map sale-history 
  {x: uint, y: uint, sale-number: uint} 
  {
    seller: principal,
    buyer: principal,
    price: uint,
    sale-block: uint
  }
)

;; Purchase land plot
(define-public (purchase-land (x uint) (y uint))
  (let 
    (
      (existing-plot (map-get? land-plots {x: x, y: y}))
      (land-price (calculate-land-price x y))
      (owner-data (default-to 
                    {total-plots: u0, total-value: u0, first-purchase-block: u0}
                    (map-get? owner-plots tx-sender)))
      (current-block block-height)
    )
    
    ;; Validate coordinates and ownership
    (asserts! (and (< x (var-get world-size-x)) (< y (var-get world-size-y))) err-invalid-coordinates)
    (asserts! (is-none existing-plot) err-already-owned)
    
    ;; Transfer payment
    (try! (stx-transfer? land-price tx-sender contract-owner))
    
    ;; Create land plot
    (map-set land-plots {x: x, y: y}
      {
        owner: tx-sender,
        price: land-price,
        for-sale: false,
        last-sale-price: land-price,
        development-level: u0,
        resource-value: (calculate-resource-value x y),
        purchase-block: current-block
      }
    )
    
    ;; Update owner tracking
    (map-set owner-plots tx-sender
      {
        total-plots: (+ (get total-plots owner-data) u1),
        total-value: (+ (get total-value owner-data) land-price),
        first-purchase-block: (if (is-eq (get total-plots owner-data) u0) current-block (get first-purchase-block owner-data))
      }
    )
    
    ;; Record sale history
    (map-set sale-history {x: x, y: y, sale-number: u1}
      {
        seller: contract-owner,
        buyer: tx-sender,
        price: land-price,
        sale-block: current-block
      }
    )
    
    (ok true)
  )
)

;; Calculate land price based on location
(define-private (calculate-land-price (x uint) (y uint))
  (let 
    (
      (base-price (var-get base-land-price))
      (location-multiplier (calculate-location-multiplier x y))
    )
    (/ (* base-price location-multiplier) u100)
  )
)

;; Calculate location-based price multiplier
(define-private (calculate-location-multiplier (x uint) (y uint))
  (let 
    (
      (center-x (/ (var-get world-size-x) u2))
      (center-y (/ (var-get world-size-y) u2))
      (distance-from-center (+ (abs-diff x center-x) (abs-diff y center-y)))
      (max-distance (+ center-x center-y))
    )
    ;; Higher price closer to center
    (+ u50 (/ (* u150 (- max-distance distance-from-center)) max-distance))
  )
)

;; Helper function for absolute difference
(define-private (abs-diff (a uint) (b uint))
  (if (>= a b) (- a b) (- b a))
)

;; Calculate resource value based on location
(define-private (calculate-resource-value (x uint) (y uint))
  (let 
    (
      (resource-seed (+ (* x u7) (* y u11) u13))
    )
    (mod resource-seed u1000) ;; Random resource value 0-999
  )
)

;; List land for sale
(define-public (list-land-for-sale (x uint) (y uint) (price uint))
  (let 
    (
      (plot (unwrap! (map-get? land-plots {x: x, y: y}) err-not-found))
    )
    (asserts! (is-eq (get owner plot) tx-sender) err-unauthorized)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set land-plots {x: x, y: y}
      (merge plot {for-sale: true, price: price})
    )
    (ok true)
  )
)

;; Remove land from sale
(define-public (remove-land-from-sale (x uint) (y uint))
  (let 
    (
      (plot (unwrap! (map-get? land-plots {x: x, y: y}) err-not-found))
    )
    (asserts! (is-eq (get owner plot) tx-sender) err-unauthorized)
    
    (map-set land-plots {x: x, y: y}
      (merge plot {for-sale: false})
    )
    (ok true)
  )
)

;; Buy land from marketplace
(define-public (buy-land (x uint) (y uint))
  (let 
    (
      (plot (unwrap! (map-get? land-plots {x: x, y: y}) err-not-found))
      (sale-price (get price plot))
      (marketplace-cut (/ (* sale-price (var-get marketplace-fee)) u10000))
      (seller-amount (- sale-price marketplace-cut))
      (seller (get owner plot))
      (buyer-data (default-to 
                    {total-plots: u0, total-value: u0, first-purchase-block: u0}
                    (map-get? owner-plots tx-sender)))
      (seller-data (unwrap! (map-get? owner-plots seller) err-not-found))
      (current-block block-height)
    )
    
    (asserts! (get for-sale plot) err-not-for-sale)
    (asserts! (not (is-eq tx-sender seller)) err-unauthorized)
    
    ;; Transfer payment
    (try! (stx-transfer? seller-amount tx-sender seller))
    (try! (stx-transfer? marketplace-cut tx-sender contract-owner))
    
    ;; Update plot ownership
    (map-set land-plots {x: x, y: y}
      (merge plot 
        {
          owner: tx-sender,
          for-sale: false,
          last-sale-price: sale-price,
          purchase-block: current-block
        }
      )
    )
    
    ;; Update buyer ownership tracking
    (map-set owner-plots tx-sender
      {
        total-plots: (+ (get total-plots buyer-data) u1),
        total-value: (+ (get total-value buyer-data) sale-price),
        first-purchase-block: (if (is-eq (get total-plots buyer-data) u0) current-block (get first-purchase-block buyer-data))
      }
    )
    
    ;; Update seller ownership tracking
    (map-set owner-plots seller
      {
        total-plots: (- (get total-plots seller-data) u1),
        total-value: (- (get total-value seller-data) sale-price),
        first-purchase-block: (get first-purchase-block seller-data)
      }
    )
    
    ;; Record sale history
    (let 
      (
        (sale-count (get-sale-count x y))
      )
      (map-set sale-history {x: x, y: y, sale-number: (+ sale-count u1)}
        {
          seller: seller,
          buyer: tx-sender,
          price: sale-price,
          sale-block: current-block
        }
      )
    )
    
    (ok true)
  )
)

;; Get sale count for a plot
(define-private (get-sale-count (x uint) (y uint))
  (if (is-some (map-get? sale-history {x: x, y: y, sale-number: u1})) u1 u0)
)

;; Develop land (add improvements)
(define-public (develop-land (x uint) (y uint) (investment uint))
  (let 
    (
      (plot (unwrap! (map-get? land-plots {x: x, y: y}) err-not-found))
    )
    (asserts! (is-eq (get owner plot) tx-sender) err-unauthorized)
    (asserts! (> investment u0) err-invalid-price)
    (asserts! (< (get development-level plot) u10) err-invalid-price) ;; Max level 10
    
    ;; Transfer development cost
    (try! (stx-transfer? investment tx-sender contract-owner))
    
    ;; Update land development level and value
    (map-set land-plots {x: x, y: y}
      (merge plot 
        {
          development-level: (+ (get development-level plot) u1),
          resource-value: (+ (get resource-value plot) (/ investment u2))
        }
      )
    )
    
    (ok true)
  )
)

;; Harvest resources from land
(define-public (harvest-resources (x uint) (y uint))
  (let 
    (
      (plot (unwrap! (map-get? land-plots {x: x, y: y}) err-not-found))
      (harvest-amount (/ (get resource-value plot) u10))
    )
    (asserts! (is-eq (get owner plot) tx-sender) err-unauthorized)
    (asserts! (> (get development-level plot) u0) err-unauthorized) ;; Need development
    (asserts! (> harvest-amount u0) err-invalid-price)
    
    ;; Update land resource value (reduce after harvest)
    (map-set land-plots {x: x, y: y}
      (merge plot 
        {
          resource-value: (- (get resource-value plot) harvest-amount)
        }
      )
    )
    
    ;; Transfer harvested resources as STX (simplified)
    (try! (as-contract (stx-transfer? harvest-amount tx-sender (get owner plot))))
    
    (ok harvest-amount)
  )
)

;; Get land plot information
(define-read-only (get-land-plot (x uint) (y uint))
  (map-get? land-plots {x: x, y: y})
)

;; Get owner's plots
(define-read-only (get-owner-plots (owner principal))
  (map-get? owner-plots owner)
)

;; Get sale history
(define-read-only (get-sale-history (x uint) (y uint) (sale-number uint))
  (map-get? sale-history {x: x, y: y, sale-number: sale-number})
)

;; Check if coordinates are valid
(define-read-only (are-coordinates-valid (x uint) (y uint))
  (and (< x (var-get world-size-x)) (< y (var-get world-size-y)))
)

;; Check if land is owned
(define-read-only (is-land-owned (x uint) (y uint))
  (is-some (map-get? land-plots {x: x, y: y}))
)

;; Get land price for unowned land
(define-read-only (get-land-price (x uint) (y uint))
  (if (is-land-owned x y)
    none
    (some (calculate-land-price x y))
  )
)

;; Get world size
(define-read-only (get-world-size)
  {x: (var-get world-size-x), y: (var-get world-size-y)}
)

;; Get marketplace settings
(define-read-only (get-marketplace-settings)
  {
    base-land-price: (var-get base-land-price),
    marketplace-fee: (var-get marketplace-fee),
    world-size-x: (var-get world-size-x),
    world-size-y: (var-get world-size-y)
  }
)

;; Admin functions
(define-public (set-base-land-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set base-land-price new-price)
    (ok true)
  )
)

(define-public (set-marketplace-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-price) ;; Max 10% fee
    (var-set marketplace-fee new-fee)
    (ok true)
  )
)

(define-public (expand-world (new-size-x uint) (new-size-y uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-size-x (var-get world-size-x)) (>= new-size-y (var-get world-size-y))) err-invalid-coordinates)
    (var-set world-size-x new-size-x)
    (var-set world-size-y new-size-y)
    (ok true)
  )
)