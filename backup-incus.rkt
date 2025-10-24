#lang typed/racket
(require racket/cmdline)

(define (archive-name)
  (let ([date (seconds->date (current-seconds))])
    (format "~a~a~a~a~a"
            (date-year date)
            (date-month date)
            (date-day date)
            (date-hour date)
            (date-minute date))))


(: instance-name String)
(define instance-name (make-parameter ""))

(: passfile (Parameterof Path-String))
(define passfile (make-parameter ""))

(: repository (-> String))
(define (repository)
  (command-line
   #:once-each
   [("-p" "--password-file")
    pf
    "A path <password-file> containing the borg passphrase"
    (passfile pf)]
   [("-i" "--instance-name")
    instn
    "The name of the incus instance"
    (instance-name instn)]))


;; (define (main)
;;   (let*-values
;;       ([(sub borg-in _ _)
;;         (parameterize ([current-environment-variables
;;                         (current-environment-variables)])
;;           (putenv "BORG_PASSPHRASE" ())
;;           (subprocess
;;            (current-output-port)
;;            #f
;;            (current-error-port)
;;            ))])
;;     _))
