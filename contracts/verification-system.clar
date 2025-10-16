;; RightsNet Verification System Contract
;; Evidence submission, verification, and consensus management
;; Supporting contract for the Human Rights Registry

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u2001))
(define-constant ERR-EVIDENCE-NOT-FOUND (err u2002))
(define-constant ERR-INVALID-METHOD (err u2003))
(define-constant ERR-ALREADY-VERIFIED (err u2004))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u2005))
(define-constant ERR-INVALID-INPUT (err u2006))
(define-constant ERR-VERIFIER-NOT-FOUND (err u2007))
(define-constant ERR-CONSENSUS-THRESHOLD (err u2008))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Verification methods
(define-constant DOCUMENT-VERIFICATION u1)
(define-constant WITNESS-TESTIMONY u2)
(define-constant PHOTO-VIDEO-EVIDENCE u3)
(define-constant EXPERT-ANALYSIS u4)
(define-constant CROSS-REFERENCE u5)
(define-constant FORENSIC-ANALYSIS u6)

;; Verification scores
(define-constant SCORE-DISPUTED u0)
(define-constant SCORE-INCONCLUSIVE u1)
(define-constant SCORE-PROBABLE u2)
(define-constant SCORE-CONFIRMED u3)
(define-constant SCORE-VERIFIED u4)

;; Consensus requirements
(define-constant MIN-VERIFICATIONS u3)
(define-constant MIN-REPUTATION u25)
(define-constant CONSENSUS-THRESHOLD u70) ;; 70% agreement

;; ===== DATA STRUCTURES =====

;; Evidence counter
(define-data-var evidence-counter uint u0)

;; Verification counter
(define-data-var verification-counter uint u0)

;; System administrators
(define-data-var verifier-admins (list 10 principal) (list CONTRACT-OWNER))

;; Evidence submissions
(define-map evidence-submissions
  uint ;; evidence-id
  {
    submitter: principal,
    incident-id: uint,
    submission-date: uint,
    evidence-type: uint,
    evidence-hash: (string-ascii 100),
    description: (string-ascii 500),
    verification-method: uint,
    status: uint,
    consensus-score: uint,
    verification-count: uint
  }
)

;; Individual verifications
(define-map verifications
  uint ;; verification-id
  {
    verifier: principal,
    evidence-id: uint,
    verification-date: uint,
    method-used: uint,
    confidence-score: uint,
    notes: (string-ascii 300),
    supporting-evidence: (optional (string-ascii 100)),
    verified: bool
  }
)

;; Evidence verification mapping
(define-map evidence-verifications
  {evidence-id: uint, verification-id: uint}
  bool
)

;; Evidence verification counter
(define-map evidence-verification-counters
  uint ;; evidence-id
  uint ;; count
)

;; Verifier profiles and reputation
(define-map verifier-profiles
  principal
  {
    registration-date: uint,
    total-verifications: uint,
    accurate-verifications: uint,
    reputation-score: uint,
    specializations: (list 5 uint),
    active: bool,
    last-activity: uint
  }
)

;; Consensus tracking
(define-map consensus-tracking
  uint ;; evidence-id
  {
    total-verifications: uint,
    positive-verifications: uint,
    negative-verifications: uint,
    consensus-percentage: uint,
    final-determination: (optional bool),
    last-updated: uint
  }
)

;; Witness testimonies
(define-map witness-testimonies
  uint ;; testimony-id
  {
    witness: principal,
    incident-id: uint,
    testimony-date: uint,
    statement: (string-ascii 800),
    witness-type: uint,
    anonymized: bool,
    corroborated: bool,
    corroboration-count: uint
  }
)

;; Testimony counter
(define-data-var testimony-counter uint u0)

;; ===== PRIVATE FUNCTIONS =====

;; Validate verification method
(define-private (is-valid-method (method uint))
  (and (>= method u1) (<= method u6))
)

;; Validate confidence score (1-4)
(define-private (is-valid-score (score uint))
  (and (>= score u0) (<= score u4))
)

;; Check if user is verifier admin
(define-private (is-verifier-admin (user principal))
  (is-some (index-of (var-get verifier-admins) user))
)

;; Check if verifier has sufficient reputation
(define-private (has-sufficient-reputation (verifier principal))
  (let ((profile (map-get? verifier-profiles verifier)))
    (match profile
      profile-data (>= (get reputation-score profile-data) MIN-REPUTATION)
      false
    )
  )
)

;; Generate next evidence ID
(define-private (get-next-evidence-id)
  (let ((current-id (var-get evidence-counter)))
    (var-set evidence-counter (+ current-id u1))
    (+ current-id u1)
  )
)

;; Generate next verification ID
(define-private (get-next-verification-id)
  (let ((current-id (var-get verification-counter)))
    (var-set verification-counter (+ current-id u1))
    (+ current-id u1)
  )
)

;; Generate next testimony ID
(define-private (get-next-testimony-id)
  (let ((current-id (var-get testimony-counter)))
    (var-set testimony-counter (+ current-id u1))
    (+ current-id u1)
  )
)

;; Update verifier reputation
(define-private (update-verifier-reputation (verifier principal) (accurate bool))
  (let 
    (
      (current-profile (default-to 
        {
          registration-date: stacks-block-height,
          total-verifications: u0,
          accurate-verifications: u0,
          reputation-score: u50,
          specializations: (list),
          active: true,
          last-activity: u0
        }
        (map-get? verifier-profiles verifier)
      ))
      (new-total (+ (get total-verifications current-profile) u1))
      (new-accurate (if accurate (+ (get accurate-verifications current-profile) u1) (get accurate-verifications current-profile)))
      (accuracy-rate (/ (* new-accurate u100) new-total))
      (reputation-adjustment (if (>= accuracy-rate u80) u2 (if (>= accuracy-rate u60) u1 u0)))
      (new-reputation (+ (get reputation-score current-profile) reputation-adjustment))
    )
    (map-set verifier-profiles verifier
      (merge current-profile
        {
          total-verifications: new-total,
          accurate-verifications: new-accurate,
          reputation-score: new-reputation,
          last-activity: stacks-block-height
        }
      )
    )
  )
)

;; Calculate consensus for evidence
(define-private (calculate-consensus (evidence-id uint))
  (let 
    (
      (current-consensus (default-to 
        {
          total-verifications: u0,
          positive-verifications: u0,
          negative-verifications: u0,
          consensus-percentage: u0,
          final-determination: none,
          last-updated: u0
        }
        (map-get? consensus-tracking evidence-id)
      ))
      (total (get total-verifications current-consensus))
      (positive (get positive-verifications current-consensus))
      (consensus-pct (if (> total u0) (/ (* positive u100) total) u0))
      (final-det (if (and (>= total MIN-VERIFICATIONS) (>= consensus-pct CONSENSUS-THRESHOLD))
                   (some true)
                   (if (and (>= total MIN-VERIFICATIONS) (<= consensus-pct u30))
                     (some false)
                     none
                   )
                 ))
    )
    (map-set consensus-tracking evidence-id
      (merge current-consensus
        {
          consensus-percentage: consensus-pct,
          final-determination: final-det,
          last-updated: stacks-block-height
        }
      )
    )
    consensus-pct
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Submit evidence for verification
(define-public (submit-evidence
    (incident-id uint)
    (evidence-hash (string-ascii 100))
    (description (string-ascii 500))
    (evidence-type uint)
    (verification-method uint)
  )
  (let ((evidence-id (get-next-evidence-id)))
    (asserts! (is-valid-method verification-method) ERR-INVALID-METHOD)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len evidence-hash) u0) ERR-INVALID-INPUT)
    
    (map-set evidence-submissions evidence-id
      {
        submitter: tx-sender,
        incident-id: incident-id,
        submission-date: stacks-block-height,
        evidence-type: evidence-type,
        evidence-hash: evidence-hash,
        description: description,
        verification-method: verification-method,
        status: u1, ;; Submitted
        consensus-score: u0,
        verification-count: u0
      }
    )
    
    ;; Initialize verification counter
    (map-set evidence-verification-counters evidence-id u0)
    
    ;; Initialize consensus tracking
    (map-set consensus-tracking evidence-id
      {
        total-verifications: u0,
        positive-verifications: u0,
        negative-verifications: u0,
        consensus-percentage: u0,
        final-determination: none,
        last-updated: stacks-block-height
      }
    )
    
    (ok evidence-id)
  )
)

;; Verify submitted evidence
(define-public (verify-evidence
    (evidence-id uint)
    (method-used uint)
    (confidence-score uint)
    (notes (string-ascii 300))
    (supporting-evidence (optional (string-ascii 100)))
    (verified bool)
  )
  (let 
    (
      (evidence (map-get? evidence-submissions evidence-id))
      (verification-id (get-next-verification-id))
      (current-count (default-to u0 (map-get? evidence-verification-counters evidence-id)))
    )
    (asserts! (is-some evidence) ERR-EVIDENCE-NOT-FOUND)
    (asserts! (has-sufficient-reputation tx-sender) ERR-INSUFFICIENT-REPUTATION)
    (asserts! (is-valid-method method-used) ERR-INVALID-METHOD)
    (asserts! (is-valid-score confidence-score) ERR-INVALID-INPUT)
    
    ;; Store verification
    (map-set verifications verification-id
      {
        verifier: tx-sender,
        evidence-id: evidence-id,
        verification-date: stacks-block-height,
        method-used: method-used,
        confidence-score: confidence-score,
        notes: notes,
        supporting-evidence: supporting-evidence,
        verified: verified
      }
    )
    
    ;; Link verification to evidence
    (map-set evidence-verifications 
      {evidence-id: evidence-id, verification-id: verification-id}
      true
    )
    
    ;; Update counters
    (map-set evidence-verification-counters evidence-id (+ current-count u1))
    
    ;; Update evidence verification count
    (let ((evidence-data (unwrap-panic evidence)))
      (map-set evidence-submissions evidence-id
        (merge evidence-data {verification-count: (+ current-count u1)})
      )
    )
    
    ;; Update consensus tracking
    (let 
      (
        (current-consensus (unwrap-panic (map-get? consensus-tracking evidence-id)))
        (new-total (+ (get total-verifications current-consensus) u1))
        (new-positive (if verified (+ (get positive-verifications current-consensus) u1) (get positive-verifications current-consensus)))
        (new-negative (if (not verified) (+ (get negative-verifications current-consensus) u1) (get negative-verifications current-consensus)))
      )
      (map-set consensus-tracking evidence-id
        (merge current-consensus
          {
            total-verifications: new-total,
            positive-verifications: new-positive,
            negative-verifications: new-negative
          }
        )
      )
    )
    
    ;; Calculate and update consensus
    (calculate-consensus evidence-id)
    
    ;; Update verifier reputation (simplified - in real system would need feedback loop)
    (update-verifier-reputation tx-sender true)
    
    (ok verification-id)
  )
)

;; Register as a verifier
(define-public (register-verifier (specializations (list 5 uint)))
  (let ((existing-profile (map-get? verifier-profiles tx-sender)))
    (asserts! (is-none existing-profile) ERR-ALREADY-VERIFIED)
    
    (map-set verifier-profiles tx-sender
      {
        registration-date: stacks-block-height,
        total-verifications: u0,
        accurate-verifications: u0,
        reputation-score: u50, ;; Starting reputation
        specializations: specializations,
        active: true,
        last-activity: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Submit witness testimony
(define-public (submit-testimony
    (incident-id uint)
    (statement (string-ascii 800))
    (witness-type uint)
    (anonymized bool)
  )
  (let ((testimony-id (get-next-testimony-id)))
    (asserts! (> (len statement) u0) ERR-INVALID-INPUT)
    
    (map-set witness-testimonies testimony-id
      {
        witness: tx-sender,
        incident-id: incident-id,
        testimony-date: stacks-block-height,
        statement: statement,
        witness-type: witness-type,
        anonymized: anonymized,
        corroborated: false,
        corroboration-count: u0
      }
    )
    (ok testimony-id)
  )
)

;; Corroborate witness testimony
(define-public (corroborate-testimony (testimony-id uint))
  (let ((testimony (map-get? witness-testimonies testimony-id)))
    (asserts! (is-some testimony) ERR-EVIDENCE-NOT-FOUND)
    
    (let ((testimony-data (unwrap-panic testimony)))
      (map-set witness-testimonies testimony-id
        (merge testimony-data
          {
            corroborated: true,
            corroboration-count: (+ (get corroboration-count testimony-data) u1)
          }
        )
      )
    )
    (ok true)
  )
)

;; Add verifier admin (admin only)
(define-public (add-verifier-admin (new-admin principal))
  (let ((current-admins (var-get verifier-admins)))
    (asserts! (is-verifier-admin tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-none (index-of current-admins new-admin)) ERR-ALREADY-VERIFIED)
    
    (var-set verifier-admins (unwrap! (as-max-len? (append current-admins new-admin) u10) ERR-INVALID-INPUT))
    (ok true)
  )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get evidence submission
(define-read-only (get-evidence (evidence-id uint))
  (map-get? evidence-submissions evidence-id)
)

;; Get verification details
(define-read-only (get-verification (verification-id uint))
  (map-get? verifications verification-id)
)

;; Get witness testimony
(define-read-only (get-testimony (testimony-id uint))
  (map-get? witness-testimonies testimony-id)
)

;; Get verifier profile
(define-read-only (get-verifier-profile (verifier principal))
  (map-get? verifier-profiles verifier)
)

;; Get consensus status
(define-read-only (get-consensus-status (evidence-id uint))
  (map-get? consensus-tracking evidence-id)
)

;; Get evidence verification count
(define-read-only (get-evidence-verification-count (evidence-id uint))
  (map-get? evidence-verification-counters evidence-id)
)

;; Get total evidence count
(define-read-only (get-total-evidence)
  (var-get evidence-counter)
)

;; Get total verifications count
(define-read-only (get-total-verifications)
  (var-get verification-counter)
)

;; Check if user is verifier admin
(define-read-only (is-user-verifier-admin (user principal))
  (is-verifier-admin user)
)

;; Get verifier admin list
(define-read-only (get-verifier-admin-list)
  (var-get verifier-admins)
)

