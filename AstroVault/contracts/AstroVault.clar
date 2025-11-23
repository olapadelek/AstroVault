;; AstroVault - ERC-721 equivalent NFT contract for Stacks blockchain
;; An intergalactic artifact collection system with exploration, discovery, and trading capabilities

;; Define the NFT
(define-non-fungible-token astro-gem uint)

;; Constants
(define-constant prime-vault tx-sender)
(define-constant err-vault-only (err u100))
(define-constant err-not-gem-holder (err u101))
(define-constant err-gem-not-found (err u102))
(define-constant err-vault-sealed (err u103))
(define-constant err-max-capacity-reached (err u104))
(define-constant err-batch-limit-exceeded (err u105))
(define-constant err-vault-offline (err u106))
(define-constant err-invalid-fee-rate (err u107))
(define-constant err-gem-exists (err u108))
(define-constant err-insufficient-flux (err u109))
(define-constant err-warp-blocked (err u110))

;; Data variables
(define-data-var last-gem-id uint u0)
(define-data-var vault-base-uri (string-ascii 256) "https://api.astrovault.space/gems/")
(define-data-var vault-sealed bool false)
(define-data-var max-capacity uint u10000)
(define-data-var vault-online bool true)
(define-data-var fee-rate uint u500) ;; 5% = 500 basis points
(define-data-var flux-reserve principal tx-sender)
(define-data-var flux-cost uint u0) ;; Price in microSTX

;; Data maps
(define-map gem-vault uint {
    code: (string-ascii 64),
    sector: (string-ascii 256),
    zone: (string-ascii 256),
    specs: (string-ascii 512)
})

(define-map warp-access {holder: principal, warper: principal} bool)
(define-map gem-delegates uint principal)
(define-map holder-gem-count principal uint)
(define-map vault-members principal bool)
(define-map gem-price uint uint)
(define-map gem-shield uint bool)

;; Private functions
(define-private (is-gem-holder (gem-id uint) (user principal))
    (is-eq user (unwrap! (nft-get-owner? astro-gem gem-id) false)))

(define-private (is-warper-allowed (holder principal) (warper principal))
    (default-to false (map-get? warp-access {holder: holder, warper: warper})))

(define-private (is-gem-delegate (gem-id uint) (user principal))
    (match (map-get? gem-delegates gem-id)
        delegate (is-eq delegate user)
        false))

(define-private (is-vault-member (user principal))
    (default-to false (map-get? vault-members user)))

(define-private (update-holder-gem-count (holder principal) (delta int))
    (let ((current-count (default-to u0 (map-get? holder-gem-count holder))))
        (if (> delta 0)
            (map-set holder-gem-count holder (+ current-count (to-uint delta)))
            (map-set holder-gem-count holder (if (>= current-count (to-uint (- delta))) 
                                                (- current-count (to-uint (- delta))) 
                                                u0)))))

(define-private (calculate-fee (price uint))
    (/ (* price (var-get fee-rate)) u10000))

(define-private (add-vault-member-helper (user principal))
    (map-set vault-members user true))

;; Read-only functions
(define-read-only (get-last-gem-id)
    (ok (var-get last-gem-id)))

(define-read-only (get-gem-uri (gem-id uint))
    (ok (concat (var-get vault-base-uri) "gem")))

(define-read-only (get-gem-holder (gem-id uint))
    (ok (nft-get-owner? astro-gem gem-id)))

(define-read-only (get-gem-vault (gem-id uint))
    (map-get? gem-vault gem-id))

(define-read-only (get-max-capacity)
    (ok (var-get max-capacity)))

(define-read-only (get-vault-base-uri)
    (ok (var-get vault-base-uri)))

(define-read-only (get-vault-status)
    (ok (var-get vault-online)))

(define-read-only (get-fee-info)
    (ok {rate: (var-get fee-rate), reserve: (var-get flux-reserve)}))

(define-read-only (get-flux-cost)
    (ok (var-get flux-cost)))

(define-read-only (gem-balance-of (holder principal))
    (ok (default-to u0 (map-get? holder-gem-count holder))))

(define-read-only (get-gem-delegate (gem-id uint))
    (map-get? gem-delegates gem-id))

(define-read-only (is-warper-for-all (holder principal) (warper principal))
    (is-warper-allowed holder warper))

(define-read-only (total-gems-minted)
    (ok (var-get last-gem-id)))

(define-read-only (get-gem-price (gem-id uint))
    (map-get? gem-price gem-id))

(define-read-only (is-gem-shield-active (gem-id uint))
    (default-to false (map-get? gem-shield gem-id)))

;; Public functions

;; Mint a new gem NFT (vault only)
(define-public (mint-gem (recipient principal) (code (string-ascii 64)) (sector (string-ascii 256)) (zone (string-ascii 256)) (specs (string-ascii 512)))
    (let 
        (
            (gem-id (+ (var-get last-gem-id) u1))
            (mint-cost (var-get flux-cost))
        )
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (asserts! (var-get vault-online) err-vault-offline)
        (asserts! (<= gem-id (var-get max-capacity)) err-max-capacity-reached)
        (if (> mint-cost u0)
            (try! (stx-transfer? mint-cost tx-sender (var-get flux-reserve)))
            true)
        (try! (nft-mint? astro-gem gem-id recipient))
        (map-set gem-vault gem-id {
            code: code,
            sector: sector, 
            zone: zone,
            specs: specs
        })
        (update-holder-gem-count recipient 1)
        (var-set last-gem-id gem-id)
        (ok gem-id)))

;; Public gem minting (for vault members or open vault)
(define-public (public-mint-gem (code (string-ascii 64)) (sector (string-ascii 256)) (zone (string-ascii 256)) (specs (string-ascii 512)))
    (let 
        (
            (gem-id (+ (var-get last-gem-id) u1))
            (mint-cost (var-get flux-cost))
        )
        (asserts! (var-get vault-online) err-vault-offline)
        (asserts! (or (is-vault-member tx-sender) (is-eq (var-get flux-cost) u0)) err-vault-only)
        (asserts! (<= gem-id (var-get max-capacity)) err-max-capacity-reached)
        (if (> mint-cost u0)
            (try! (stx-transfer? mint-cost tx-sender (var-get flux-reserve)))
            true)
        (try! (nft-mint? astro-gem gem-id tx-sender))
        (map-set gem-vault gem-id {
            code: code,
            sector: sector, 
            zone: zone,
            specs: specs
        })
        (update-holder-gem-count tx-sender 1)
        (var-set last-gem-id gem-id)
        (ok gem-id)))

;; Warp gem NFT (enhanced with shield check)
(define-public (warp-gem (gem-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (var-get vault-online) err-vault-offline)
        (asserts! (not (is-gem-shield-active gem-id)) err-warp-blocked)
        (asserts! (or (is-gem-holder gem-id tx-sender) 
                     (is-warper-allowed sender tx-sender)
                     (is-gem-delegate gem-id tx-sender))
                 err-not-gem-holder)
        (update-holder-gem-count sender -1)
        (update-holder-gem-count recipient 1)
        (map-delete gem-delegates gem-id)
        (nft-transfer? astro-gem gem-id sender recipient)))

;; Safe warp with data
(define-public (safe-warp-gem (gem-id uint) (sender principal) (recipient principal) (data (buff 34)))
    (begin
        (try! (warp-gem gem-id sender recipient))
        (print data)
        (ok true)))

;; Authorize specific gem
(define-public (authorize-gem-warper (gem-id uint) (spender principal))
    (let ((holder (unwrap! (nft-get-owner? astro-gem gem-id) err-gem-not-found)))
        (asserts! (is-eq tx-sender holder) err-not-gem-holder)
        (ok (map-set gem-delegates gem-id spender))))

;; Set warper authorization
(define-public (set-warp-auth (warper principal) (authorized bool))
    (ok (map-set warp-access {holder: tx-sender, warper: warper} authorized)))

;; Burn gem
(define-public (burn-gem (gem-id uint))
    (let ((holder (unwrap! (nft-get-owner? astro-gem gem-id) err-gem-not-found)))
        (asserts! (is-eq tx-sender holder) err-not-gem-holder)
        (asserts! (not (is-gem-shield-active gem-id)) err-warp-blocked)
        (update-holder-gem-count holder -1)
        (map-delete gem-vault gem-id)
        (map-delete gem-delegates gem-id)
        (map-delete gem-price gem-id)
        (map-delete gem-shield gem-id)
        (nft-burn? astro-gem gem-id holder)))

;; Marketplace functions
(define-public (list-gem (gem-id uint) (price uint))
    (let ((holder (unwrap! (nft-get-owner? astro-gem gem-id) err-gem-not-found)))
        (asserts! (is-eq tx-sender holder) err-not-gem-holder)
        (asserts! (> price u0) err-invalid-fee-rate)
        (ok (map-set gem-price gem-id price))))

(define-public (unlist-gem (gem-id uint))
    (let ((holder (unwrap! (nft-get-owner? astro-gem gem-id) err-gem-not-found)))
        (asserts! (is-eq tx-sender holder) err-not-gem-holder)
        (ok (map-delete gem-price gem-id))))

(define-public (buy-gem (gem-id uint))
    (let 
        (
            (holder (unwrap! (nft-get-owner? astro-gem gem-id) err-gem-not-found))
            (sale-price (unwrap! (map-get? gem-price gem-id) err-gem-not-found))
            (platform-fee (calculate-fee sale-price))
            (holder-payment (- sale-price platform-fee))
        )
        (asserts! (not (is-eq tx-sender holder)) err-not-gem-holder)
        (try! (stx-transfer? platform-fee tx-sender (var-get flux-reserve)))
        (try! (stx-transfer? holder-payment tx-sender holder))
        (try! (warp-gem gem-id holder tx-sender))
        (map-delete gem-price gem-id)
        (ok true)))

;; Admin functions

(define-public (pause-vault)
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (var-set vault-online false))))

(define-public (resume-vault)
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (var-set vault-online true))))

(define-public (set-flux-cost (new-cost uint))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (var-set flux-cost new-cost))))

(define-public (add-vault-member (user principal))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (map-set vault-members user true))))

(define-public (remove-vault-member (user principal))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (map-delete vault-members user))))

(define-public (batch-add-members (users (list 50 principal)))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (map add-vault-member-helper users))))

(define-public (activate-shield (gem-id uint))
    (let ((holder (unwrap! (nft-get-owner? astro-gem gem-id) err-gem-not-found)))
        (asserts! (is-eq tx-sender holder) err-not-gem-holder)
        (ok (map-set gem-shield gem-id true))))

(define-public (deactivate-shield (gem-id uint))
    (let ((holder (unwrap! (nft-get-owner? astro-gem gem-id) err-gem-not-found)))
        (asserts! (is-eq tx-sender holder) err-not-gem-holder)
        (ok (map-delete gem-shield gem-id))))

(define-public (set-fee-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (asserts! (<= new-rate u2000) err-invalid-fee-rate)
        (ok (var-set fee-rate new-rate))))

(define-public (set-flux-reserve (new-reserve principal))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (var-set flux-reserve new-reserve))))

(define-public (emergency-withdraw)
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (let ((balance (stx-get-balance (as-contract tx-sender))))
            (if (> balance u0)
                (match (stx-transfer? balance (as-contract tx-sender) prime-vault)
                    success (ok balance)
                    error (err error))
                (ok u0)))))

(define-public (set-vault-base-uri (new-uri (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (asserts! (not (var-get vault-sealed)) err-vault-sealed)
        (ok (var-set vault-base-uri new-uri))))

(define-public (seal-vault)
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (var-set vault-sealed true))))

(define-public (set-max-capacity (new-capacity uint))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (ok (var-set max-capacity new-capacity))))

(define-public (batch-mint (recipient principal) (count uint) (base-code (string-ascii 50)) (sector (string-ascii 256)) (zone (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender prime-vault) err-vault-only)
        (asserts! (<= count u10) err-batch-limit-exceeded)
        (asserts! (<= (+ (var-get last-gem-id) count) (var-get max-capacity)) err-max-capacity-reached)
        (fold batch-mint-fold (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {
            recipient: recipient,
            base-code: base-code,
            sector: sector,
            zone: zone,
            count: count,
            current: u0,
            success: true
        })
        (ok count)))

(define-private (batch-mint-fold (n uint) (data {recipient: principal, base-code: (string-ascii 50), sector: (string-ascii 256), zone: (string-ascii 256), count: uint, current: uint, success: bool}))
    (if (and (get success data) (<= (+ (get current data) u1) (get count data)))
        (let ((gem-code (default-to "Gem" (as-max-len? (concat (get base-code data) " ") u64))))
            (match (mint-gem (get recipient data) gem-code (get sector data) (get zone data) "")
                success (merge data {current: (+ (get current data) u1)})
                error (merge data {success: false})))
        data))

;; Initialize contract
(begin
    (print "AstroVault NFT contract deployed successfully")
    (print {prime-vault: prime-vault, max-capacity: (var-get max-capacity)}))