;; RightsNet Human Rights Registry Contract
;; Immutable registry for documenting human rights violations and protections
;; Built for transparency, accountability, and justice

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u1001))
(define-constant ERR-INVALID-CATEGORY (err u1002))
(define-constant ERR-INVALID-SEVERITY (err u1003))
(define-constant ERR-INCIDENT-NOT-FOUND (err u1004))
(define-constant ERR-INVALID-STATUS (err u1005))
(define-constant ERR-ALREADY-EXISTS (err u1006))
(define-constant ERR-INVALID-INPUT (err u1007))
(define-constant ERR-PERMISSION-DENIED (err u1008))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Incident categories (1-10)
(define-constant CIVIL-POLITICAL-RIGHTS u1)
(define-constant ECONOMIC-SOCIAL-RIGHTS u2)
(define-constant CULTURAL-RIGHTS u3)
(define-constant WOMENS-RIGHTS u4)
(define-constant CHILDRENS-RIGHTS u5)
(define-constant MINORITY-RIGHTS u6)
(define-constant REFUGEE-RIGHTS u7)
(define-constant EXPRESSION-RIGHTS u8)
(define-constant LIFE-SECURITY-RIGHTS u9)
(define-constant DUE-PROCESS-RIGHTS u10)

;; Severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Incident status
(define-constant STATUS-REPORTED u1)
(define-constant STATUS-INVESTIGATING u2)
(define-constant STATUS-VERIFIED u3)
(define-constant STATUS-DISPUTED u4)
(define-constant STATUS-RESOLVED u5)
(define-constant STATUS-ARCHIVED u6)

;; ===== DATA STRUCTURES =====

;; Counter for incident IDs
(define-data-var incident-counter uint u0)

;; Registry admins
(define-data-var admin-list (list 20 principal) (list CONTRACT-OWNER))

;; Main incident registry
(define-map incidents
  uint ;; incident-id
  {
    reporter: principal,
    incident-date: uint,
    report-date: uint,
    location: (string-ascii 100),
    category: uint,
    severity: uint,
    title: (string-ascii 200),
    description: (string-ascii 1000),
    evidence-hash: (string-ascii 100),
    victim-count: uint,
    status: uint,
    anonymous: bool,
    verified: bool,
    verification-count: uint
  }
)

;; Additional incident metadata
(define-map incident-metadata
  uint ;; incident-id
  {
    perpetrator-info: (string-ascii 500),
    victim-demographics: (string-ascii 300),
    impact-assessment: (string-ascii 500),
    legal-references: (string-ascii 300),
    follow-up-actions: (string-ascii 400)
  }
)

;; Incident updates and timeline
(define-map incident-updates
  {incident-id: uint, update-id: uint}
  {
    updater: principal,
    timestamp: uint,
    update-type: uint,
    content: (string-ascii 500),
    evidence-hash: (optional (string-ascii 100))
  }
)

;; Update counter per incident
(define-map incident-update-counters
  uint ;; incident-id
  uint ;; update-count
)

;; Reporter statistics
(define-map reporter-stats
  principal
  {
    total-reports: uint,
    verified-reports: uint,
    reputation-score: uint,
    last-activity: uint
  }
)

;; Category statistics
(define-map category-stats
  uint ;; category
  {
    total-incidents: uint,
    critical-count: uint,
    verified-count: uint,
    last-incident: uint
  }
)

;; ===== PRIVATE FUNCTIONS =====

;; Validate incident category
(define-private (is-valid-category (category uint))
  (and (>= category u1) (<= category u10))
)

;; Validate severity level
(define-private (is-valid-severity (severity uint))
  (and (>= severity u1) (<= severity u4))
)

;; Validate status
(define-private (is-valid-status (status uint))
  (and (>= status u1) (<= status u6))
)

;; Check if user is admin
(define-private (is-admin (user principal))
  (is-some (index-of (var-get admin-list) user))
)

;; Generate next incident ID
(define-private (get-next-incident-id)
  (let ((current-id (var-get incident-counter)))
    (var-set incident-counter (+ current-id u1))
    (+ current-id u1)
  )
)

;; Update reporter statistics
(define-private (update-reporter-stats (reporter principal) (verified bool))
  (let 
    (
      (current-stats (default-to 
        {total-reports: u0, verified-reports: u0, reputation-score: u50, last-activity: u0}
        (map-get? reporter-stats reporter)
      ))
      (new-verified (if verified (+ (get verified-reports current-stats) u1) (get verified-reports current-stats)))
      (new-total (+ (get total-reports current-stats) u1))
      (new-reputation (if verified (+ (get reputation-score current-stats) u5) (get reputation-score current-stats)))
    )
    (map-set reporter-stats reporter
      {
        total-reports: new-total,
        verified-reports: new-verified,
        reputation-score: new-reputation,
        last-activity: stacks-block-height
      }
    )
  )
)

;; Update category statistics
(define-private (update-category-stats (category uint) (severity uint) (verified bool))
  (let 
    (
      (current-stats (default-to 
        {total-incidents: u0, critical-count: u0, verified-count: u0, last-incident: u0}
        (map-get? category-stats category)
      ))
      (new-total (+ (get total-incidents current-stats) u1))
      (new-critical (if (is-eq severity SEVERITY-CRITICAL) (+ (get critical-count current-stats) u1) (get critical-count current-stats)))
      (new-verified (if verified (+ (get verified-count current-stats) u1) (get verified-count current-stats)))
    )
    (map-set category-stats category
      {
        total-incidents: new-total,
        critical-count: new-critical,
        verified-count: new-verified,
        last-incident: stacks-block-height
      }
    )
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Submit a new human rights incident
(define-public (submit-incident 
    (incident-date uint)
    (location (string-ascii 100))
    (category uint)
    (severity uint)
    (title (string-ascii 200))
    (description (string-ascii 1000))
    (evidence-hash (string-ascii 100))
    (victim-count uint)
    (anonymous bool)
  )
  (let 
    (
      (incident-id (get-next-incident-id))
      (reporter tx-sender)
    )
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (is-valid-severity severity) ERR-INVALID-SEVERITY)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    
    ;; Store main incident data
    (map-set incidents incident-id
      {
        reporter: reporter,
        incident-date: incident-date,
        report-date: stacks-block-height,
        location: location,
        category: category,
        severity: severity,
        title: title,
        description: description,
        evidence-hash: evidence-hash,
        victim-count: victim-count,
        status: STATUS-REPORTED,
        anonymous: anonymous,
        verified: false,
        verification-count: u0
      }
    )
    
    ;; Initialize update counter
    (map-set incident-update-counters incident-id u0)
    
    ;; Update statistics
    (update-reporter-stats reporter false)
    (update-category-stats category severity false)
    
    (ok incident-id)
  )
)

;; Add metadata to an incident (admin only)
(define-public (add-incident-metadata
    (incident-id uint)
    (perpetrator-info (string-ascii 500))
    (victim-demographics (string-ascii 300))
    (impact-assessment (string-ascii 500))
    (legal-references (string-ascii 300))
    (follow-up-actions (string-ascii 400))
  )
  (let ((incident (map-get? incidents incident-id)))
    (asserts! (is-admin tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some incident) ERR-INCIDENT-NOT-FOUND)
    
    (map-set incident-metadata incident-id
      {
        perpetrator-info: perpetrator-info,
        victim-demographics: victim-demographics,
        impact-assessment: impact-assessment,
        legal-references: legal-references,
        follow-up-actions: follow-up-actions
      }
    )
    (ok true)
  )
)

;; Update incident status (admin only)
(define-public (update-incident-status (incident-id uint) (new-status uint))
  (let ((incident (map-get? incidents incident-id)))
    (asserts! (is-admin tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some incident) ERR-INCIDENT-NOT-FOUND)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    
    (map-set incidents incident-id 
      (merge (unwrap-panic incident) {status: new-status})
    )
    (ok true)
  )
)

;; Mark incident as verified (admin only)
(define-public (verify-incident (incident-id uint))
  (let ((incident (map-get? incidents incident-id)))
    (asserts! (is-admin tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some incident) ERR-INCIDENT-NOT-FOUND)
    
    (let ((incident-data (unwrap-panic incident)))
      (map-set incidents incident-id 
        (merge incident-data 
          {
            verified: true,
            verification-count: (+ (get verification-count incident-data) u1),
            status: STATUS-VERIFIED
          }
        )
      )
      ;; Update reporter and category stats
      (update-reporter-stats (get reporter incident-data) true)
      (update-category-stats (get category incident-data) (get severity incident-data) true)
      (ok true)
    )
  )
)

;; Add an update to an incident
(define-public (add-incident-update
    (incident-id uint)
    (update-type uint)
    (content (string-ascii 500))
    (evidence-hash (optional (string-ascii 100)))
  )
  (let 
    (
      (incident (map-get? incidents incident-id))
      (current-updates (default-to u0 (map-get? incident-update-counters incident-id)))
      (new-update-id (+ current-updates u1))
    )
    (asserts! (is-some incident) ERR-INCIDENT-NOT-FOUND)
    (asserts! (> (len content) u0) ERR-INVALID-INPUT)
    
    ;; Store the update
    (map-set incident-updates 
      {incident-id: incident-id, update-id: new-update-id}
      {
        updater: tx-sender,
        timestamp: stacks-block-height,
        update-type: update-type,
        content: content,
        evidence-hash: evidence-hash
      }
    )
    
    ;; Update counter
    (map-set incident-update-counters incident-id new-update-id)
    
    (ok new-update-id)
  )
)

;; Add a new admin (admin only)
(define-public (add-admin (new-admin principal))
  (let ((current-admins (var-get admin-list)))
    (asserts! (is-admin tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-none (index-of current-admins new-admin)) ERR-ALREADY-EXISTS)
    
    (var-set admin-list (unwrap! (as-max-len? (append current-admins new-admin) u20) ERR-INVALID-INPUT))
    (ok true)
  )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get incident by ID
(define-read-only (get-incident (incident-id uint))
  (map-get? incidents incident-id)
)

;; Get incident metadata
(define-read-only (get-incident-metadata (incident-id uint))
  (map-get? incident-metadata incident-id)
)

;; Get incident update
(define-read-only (get-incident-update (incident-id uint) (update-id uint))
  (map-get? incident-updates {incident-id: incident-id, update-id: update-id})
)

;; Get total incidents count
(define-read-only (get-total-incidents)
  (var-get incident-counter)
)

;; Get reporter statistics
(define-read-only (get-reporter-stats (reporter principal))
  (map-get? reporter-stats reporter)
)

;; Get category statistics  
(define-read-only (get-category-stats (category uint))
  (map-get? category-stats category)
)

;; Check if user is admin
(define-read-only (is-user-admin (user principal))
  (is-admin user)
)

;; Get admin list
(define-read-only (get-admin-list)
  (var-get admin-list)
)

