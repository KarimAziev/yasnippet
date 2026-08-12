;;; yasnippet-extras.el --- Opinionated Yasnippet commands -*- lexical-binding: t; -*-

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

;; Small interactive commands used by the opinionated Yasnippet fork.
;; Keeping them separate from `yasnippet.el' makes upstream updates easier to
;; review and merge.

;;; Code:

(require 'yasnippet)

;;;###autoload
(defun yas-snippet-dwim ()
  "Enable Yasnippet and invoke the configured snippet picker.
Use `ivy-yasnippet' when Ivy owns completion and that command is available;
otherwise invoke `yas-insert-snippet'."
  (interactive)
  (unless (bound-and-true-p yas-minor-mode)
    (yas-minor-mode 1))
  (call-interactively
   (if (and (eq completing-read-function 'ivy-completing-read)
            (fboundp 'ivy-yasnippet))
       #'ivy-yasnippet
     #'yas-insert-snippet)))

(provide 'yasnippet-extras)
;;; yasnippet-extras.el ends here
