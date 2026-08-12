;;; yasnippet-extras-tests.el --- Tests for fork additions -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Karim Aziiev

;; Author: Karim Aziiev <karim.aziiev@gmail.com>
;; Keywords: convenience, emulation

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Focused tests for the opinionated fork additions in `yasnippet.el'.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'yasnippet)

(ert-deftest yas-snippet-dwim-enables-mode-and-inserts ()
  "Enable `yas-minor-mode' before invoking the standard snippet picker."
  (let ((yas-minor-mode nil)
        (completing-read-function #'completing-read-default)
        called)
    (cl-letf (((symbol-function 'yas-minor-mode)
               (lambda (&optional _arg)
                 (setq yas-minor-mode t)))
              ((symbol-function 'yas-insert-snippet)
               (lambda ()
                 (interactive)
                 (setq called 'yas-insert-snippet))))
      (call-interactively #'yas-snippet-dwim))
    (should yas-minor-mode)
    (should (eq called 'yas-insert-snippet))))

(ert-deftest yas-snippet-dwim-prefers-ivy-yasnippet ()
  "Use `ivy-yasnippet' when Ivy is the active completion frontend."
  (let ((yas-minor-mode t)
        (completing-read-function 'ivy-completing-read)
        called)
    (cl-letf (((symbol-function 'yas-minor-mode)
               (lambda (&optional _arg)
                 (ert-fail "Yasnippet was already enabled")))
              ((symbol-function 'yas-insert-snippet)
               (lambda ()
                 (interactive)
                 (ert-fail "The standard picker was invoked")))
              ((symbol-function 'ivy-yasnippet)
               (lambda ()
                 (interactive)
                 (setq called 'ivy-yasnippet))))
      (call-interactively #'yas-snippet-dwim))
    (should (eq called 'ivy-yasnippet))))

(ert-deftest yasnippet-completing-read-annotated-supplies-metadata ()
  "Normalize candidates and expose their descriptions as annotations."
  (let (observed-candidates observed-annotations)
    (cl-letf (((symbol-function 'completing-read)
               (lambda (_prompt collection &rest _args)
                 (let* ((metadata (funcall collection "" nil 'metadata))
                        (annotation-function
                         (cdr (assq 'annotation-function (cdr metadata)))))
                   (dolist (candidate '("plain" "pair" "symbol"))
                     (should (test-completion candidate collection))
                     (push candidate observed-candidates)
                     (push (cons candidate
                                 (substring-no-properties
                                  (or (funcall annotation-function candidate)
                                      "")))
                           observed-annotations))
                   "pair"))))
      (should
       (equal
        (yasnippet-completing-read-annotated
         "Candidate: " '("plain" ("pair" . "description") symbol))
        "pair")))
    (should (equal (sort observed-candidates #'string<)
                   '("pair" "plain" "symbol")))
    (should (string-suffix-p "description"
                             (cdr (assoc "pair" observed-annotations))))))

(ert-deftest yas-elisp-new-snippet-falls-back-without-region ()
  "Keep `yas-elisp-new-snippet' callable when no region is active."
  (let (called)
    (cl-letf (((symbol-function 'yasnippet--elisp-transform-new-snippet)
               (lambda () nil))
              ((symbol-function 'yas-new-snippet)
               (lambda ()
                 (interactive)
                 (setq called t))))
      (call-interactively #'yas-elisp-new-snippet))
    (should called)))

(ert-deftest yas-load-snippet-buffer-and-close-rebuilds-snippets ()
  "Save without confirmation, close, compile, and reload the snippets."
  (let ((buffer-file-name "/tmp/existing-snippet")
        (template (yas--make-template :name "s" :table 'table))
        calls)
    (cl-letf (((symbol-function 'yas-load-snippet-buffer)
               (lambda (&rest _args) template))
              ((symbol-function 'buffer-modified-p) (lambda () t))
              ((symbol-function 'yas--guess-snippet-directories)
               (lambda (&rest _args) '((table "/tmp/"))))
              ((symbol-function 'save-buffer)
               (lambda (&rest _args) (push 'save calls)))
              ((symbol-function 'quit-window)
               (lambda (&optional kill _window)
                 (push (list 'quit kill) calls)))
              ((symbol-function 'yas-recompile-all)
               (lambda () (push 'compile calls)))
              ((symbol-function 'yas-reload-all)
               (lambda (&rest _args) (push 'reload calls)))
              ((symbol-function 'y-or-n-p)
               (lambda (&rest _args)
                 (ert-fail "The fork must not request save confirmation"))))
      (yas-load-snippet-buffer-and-close 'table))
    (should (equal (nreverse calls)
                   '(save (quit t) compile reload)))))

(ert-deftest yas-load-snippet-buffer-and-close-uses-template-name ()
  "Save a new snippet under its template name without asking for a path."
  (let* ((snippet-directory
          (file-name-as-directory
           (make-temp-name
            (expand-file-name "yasnippet-test-" temporary-file-directory))))
         (buffer-file-name nil)
        (template (yas--make-template :name "new-snippet" :table 'table))
        saved-file renamed-buffer quit-argument)
    (cl-letf (((symbol-function 'yas-load-snippet-buffer)
               (lambda (&rest _args) template))
              ((symbol-function 'buffer-modified-p) (lambda () t))
              ((symbol-function 'yas--guess-snippet-directories)
               (lambda (&rest _args)
                 `((table ,snippet-directory))))
              ((symbol-function 'read-file-name)
               (lambda (&rest _args)
                 (ert-fail "A free template name must not prompt for a path")))
              ((symbol-function 'rename-buffer)
               (lambda (name &optional _unique)
                 (setq renamed-buffer name)))
              ((symbol-function 'save-buffer)
               (lambda (&rest _args)
                 (setq saved-file buffer-file-name)))
              ((symbol-function 'quit-window)
               (lambda (&optional kill _window)
                 (setq quit-argument kill)))
              ((symbol-function 'yas-recompile-all) #'ignore)
              ((symbol-function 'yas-reload-all) #'ignore))
      (yas-load-snippet-buffer-and-close 'table t))
    (should (equal saved-file
                   (expand-file-name "new-snippet" snippet-directory)))
    (should (equal renamed-buffer "new-snippet"))
    (should-not quit-argument)))

(provide 'yasnippet-extras-tests)
;;; yasnippet-extras-tests.el ends here
