#lang typed/racket
(require racket/cmdline)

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
                [repository : String]))

(: backup-instance (-> Config Void))
(define (backup-instance config)
  (match-define-values (_ incus-out _ _)
    (subprocess
     #f
     (current-input-port)
     (current-error-port)
     (or (find-executable-path "incus")
         (error "Cannot find the incus executable!"))
     "export"
     (Config-instance-name config)
     "--instance-only"
     "--compression=none"
     "--quiet"
     "-"))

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
       incus-out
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
  (displayln "Done!"))

(provide (struct-out Config)
         backup-instance)
