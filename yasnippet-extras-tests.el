;;; yasnippet-extras-tests.el --- Tests for yasnippet-extras -*- lexical-binding: t; -*-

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

;; Focused tests for the commands in `yasnippet-extras.el'.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'yasnippet-extras)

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

(provide 'yasnippet-extras-tests)
;;; yasnippet-extras-tests.el ends here
