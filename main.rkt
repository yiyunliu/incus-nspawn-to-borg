#lang racket
(require "./lib.rkt")

(define passfile #f)
(define-values (instance-name repository)
  (command-line
   #:once-each
   [("-p" "--passphrase-file") pf "Path of the file storing the borg repository passphrase"
                               (set! passfile pf)]
   #:args (instance-name repository)
   (values instance-name repository)))

(define config (Config instance-name passfile repository))

(backup-instance config)
