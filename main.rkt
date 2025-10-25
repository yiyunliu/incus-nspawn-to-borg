#lang racket
(require "./lib.rkt")

(define passfile #f)
(define backend 'incus)
(define-values (instance-name repository)
  (command-line
   #:once-each
   [("-p" "--passphrase-file") pf "Path of the file storing the borg repository passphrase"
                               (set! passfile pf)]
   #:once-any
   [("-c" "--incus") "Backup an incus instance (default)"
                     (void)]
   [("-n" "--nspawn") "Backup an nspawn instance"
                      (set! backend 'nspawn)]
   #:args (instance-name repository)
   (values instance-name repository)))

(define config (Config instance-name passfile repository backend))

(backup-instance config)
