#lang typed/racket

(: archive-name (-> String))
(define (archive-name)
  (let ([date (seconds->date (current-seconds))])
    (format "~a~a~a~a~a"
            (date-year date)
            (date-month date)
            (date-day date)
            (date-hour date)
            (date-minute date))))


(struct Config ([instance-name : String]
                [passfile : (U String False)]
                [repository : String]
                [backend : (U 'nspawn 'incus)]))

(: export-tar (-> (U 'nspawn 'incus) String Input-Port))
(define (export-tar backend instance-name)
  (cond
    [(eq? 'incus backend)
     (match-define-values (_ incus-out _ _)
                          (subprocess
                           #f
                           (current-input-port)
                           (current-error-port)
                           (or (find-executable-path "incus")
                               (error "Cannot find the incus executable!"))
                           "export"
                           instance-name
                           "--instance-only"
                           "--compression=none"
                           "--quiet"
                           "-"))
     incus-out]
    [(eq? 'nspawn backend)
     (match-define-values (_ nspawn-out _ _)
                          (subprocess
                           #f
                           (current-input-port)
                           (current-error-port)
                           (or (find-executable-path "importctl")
                               (error "Cannot find the importctl executable!"))
                           "--class=machine"
                           "--format=uncompressed"
                           "export-tar"
                           instance-name
                           "-"))
     nspawn-out]))

(: backup-instance (-> Config Void))
(define (backup-instance config)
  (define backup-out (export-tar
                      (Config-backend config)
                      (Config-instance-name config)))
  (match-define-values (borg-sub _ _ _)
    (parameterize ([current-environment-variables (current-environment-variables)])
      (define passfile (Config-passfile config))
      (when passfile
        (define passphrase (port->string
                            (open-input-file
                             (Config-passfile config))
                            #:close? #t))
        (putenv "BORG_PASSPHRASE" passphrase))
      (subprocess
       (current-output-port)
       backup-out
       (current-error-port)
       (or (find-executable-path "borg")
           (error "Cannot find the borg executable!"))
       "import-tar"
       "--compression"
       "zstd"
       (string-append (Config-repository config) "::" (archive-name))
       "-")))

  (displayln "Waiting for backup to finish...")
  (subprocess-wait borg-sub)
  (define exit-code (subprocess-status borg-sub))
  (if (and (number? exit-code) (zero? exit-code))
      (displayln "Done!")
      (displayln "Failed!")))

(provide (struct-out Config)
         backup-instance)
