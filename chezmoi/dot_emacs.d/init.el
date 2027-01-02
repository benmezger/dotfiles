;; -*- lexical-binding: t -*-

(use-package straight
  :custom
  (straight-use-package-by-default t)
  (straight-recipe-repositories
    '(org-elpa
       melpa
       gnu-elpa-mirror
       nongnu-elpa
       el-get
       emacsmirror-mirror)))

(use-package vertico
  :straight t
  :custom
  (vertico-cycle t)
  :init
  (vertico-mode))

(use-package general
  :straight t
  :config
  (general-evil-setup t)
  (general-override-mode 1)

  (general-create-definer my/leader-keys
    :states '(normal insert visual emacs motion)
    :keymaps 'override
    :prefix "SPC"
    :global-prefix "C-SPC"))

(use-package marginalia
  :after vertico
  :straight t
  :init (marginalia-mode))

(use-package savehist
  :straight t
  :init (savehist-mode)
  :hook (savehist-save . my/savehist-sanitize-kill-ring)
  :custom
  (savehist-additional-variables '(search-ring regexp-search-ring kill-ring))
  :config
  ;; kill ring can accumulate text properties (fonts, overlays, etc.)
  ;; that bloat the savehist file, so strip them before saving
  (defun my/savehist-sanitize-kill-ring ()
    "Strip text properties from kill-ring entries before saving."
    (setq kill-ring
      (mapcar #'substring-no-properties
        (cl-remove-if-not #'stringp kill-ring)))))

(use-package goto-chg
  :straight t)

(use-package undo-fu)

(use-package undo-fu-session
  :requires undo-fu
  :custom
  (undo-fu-session-incompatible-files '("/COMMIT_EDITMSG\\'" "/git-rebase-todo\\'"))
  :config
  (undo-fu-session-global-mode))

(use-package evil
  :straight t
  :demand t
  :requires (goto-chg undo-fu)
  :init
  (setq evil-want-keybinding nil
    evil-undo-system 'undo-fu
    evil-insert-state-cursor 'bar
    evil-search-module 'evil)
  :hook
  ((evil-insert-state-entry . my/evil-absolute-numbers)
    (evil-insert-state-exit . my/evil-relative-numbers))
  :config
  (evil-mode)

  (defun my/evil-absolute-numbers ()
    "Switch to absolute line numbers in insert mode."
    (setq display-line-numbers t))

  (defun my/evil-relative-numbers ()
    "Switch to relative line numbers in normal mode."
    (setq display-line-numbers 'relative)))

(use-package evil-collection
  :requires (evil)
  :straight t
  :after evil
  :config
  (evil-collection-init '(dired magit ibuffer helpful
                           company lsp-ui-imenu embark
                           vertico consult wgrep
                           org org-roam which-key
                           gnus xref flymake python
                           elisp-mode epa yaml-mode
                           markdown-mode docker sh-script
                           go-mode message org-agenda
                           info eshell package-menu
                           help grep ediff epa debug))
  ;; isearch C-w default yanks from buffer; delete last word instead (vim behaviour)
  (defun my/isearch-delete-word ()
    "Delete the last word from the isearch string."
    (interactive)
    (isearch-del-char (- (length isearch-string)
                        (length (replace-regexp-in-string "\\s-*\\w+$" "" isearch-string)))))
  (define-key isearch-mode-map (kbd "C-w") #'my/isearch-delete-word))

(use-package gruvbox-theme
  :straight t
  :init
  ;; gruvbox defines gnus-group-news-low and gnus-group-news-low-empty with
  ;; mutually circular inheritance.  When Circe is running it pre-loads those
  ;; faces, so reloading the theme triggers "Face inheritance results in
  ;; inheritance cycle".  Reset them first to break the cycle.
  (mapc (lambda (f) (when (facep f) (face-spec-reset-face f)))
    '(gnus-group-news-low gnus-group-news-low-empty))
  (load-theme 'gruvbox-dark-hard t)
  :config
  (custom-set-faces
    '(vertico-current ((t (:background "#3c3836" :foreground "#ebdbb2" :extend t))))))

(use-package doom-modeline
  :straight t
  :hook (after-init . doom-modeline-mode)
  :init
  ;; Disable icons to prevent a crash on macOS ARM64 (GNU Emacs bug#68940).
  ;; During init, nsterm.m's `layoutSublayersOfLayer:' fires `redisplay()'
  ;; before the face cache is fully initialised.  doom-modeline's battery
  ;; status update then calls `char-displayable-p', which reaches
  ;; `font_find_for_lface' and dereferences the corrupted cache → SIGABRT.
  ;; Keeping icons off prevents any `char-displayable-p' calls at startup.
  (when (eq system-type 'darwin)
    (setq doom-modeline-icon nil))

  (setq doom-modeline-irc-stylize #'identity
    doom-modeline-irc t))

(use-package consult
  :straight t
  :demand t
  :requires general
  :bind*
  (("C-x C-r" . consult-recent-file)
    ("C-x l"   . consult-locate))
  :general
  (my/leader-keys
    "f r" '(consult-recent-file :which-key "find recent files")
    "f f" '(consult-fd :which-key "find file")
    "f l" '(consult-locate :which-key "locate file")
    "s p" '(consult-ripgrep :which-key "rg project")
    "s b" '(consult-line :which-key "find in buffer")
    "s d" '(my/consult-rg-directory :which-key "rg directory")
    "s w"   '(:ignore t :which-key "web")
    "s w k" '(my/consult-web-kagi :which-key "kagi search")
    "s i" '(consult-imenu :which-key "imenu")
    "s a" '(xref-find-apropos :which-key "apropos symbols")
    "b b" '(consult-buffer :which-key "switch buffer")
    "j b" '(consult-bookmark :which-key "bookmark"))
  :custom
  (consult-async-min-input 0)
  :config
  (setq consult-ripgrep-args (concat consult-ripgrep-args " --hidden"))
  (defun my/consult-rg-directory ()
    "Run consult-ripgrep from the current directory."
    (interactive)
    (consult-ripgrep default-directory nil))

  (defvar consult-kagi-history nil
    "History for `my/consult-web-kagi'.")

  (defun my/consult-web-kagi ()
    (interactive)
    (let ((query
            (consult--read
              (consult--dynamic-collection
		(lambda (input)
		  (if (string-empty-p input)
                    (or consult-kagi-history nil)
                    (consult--remove-dups
                      (cons input (or consult-kagi-history nil)))))
		:min-input 0)
              :prompt "Kagi: "
              :history 'consult-kagi-history
              :preview-key nil
              :sort nil)))
      (when (and query (not (string-empty-p query)))
        (browse-url
          (format "https://kagi.com/search?q=%s"
            (url-hexify-string (consult--tofu-strip query)))))))

  (consult-customize
    consult-ripgrep consult-grep consult-git-grep consult-man
    consult-buffer consult-project-buffer consult-recent-file
    consult-imenu my/consult-rg-directory
    :group nil
    :preview-key "M-.")
  (consult-customize my/consult-rg-directory :preview-key nil)
  (setq completion-in-region-function #'consult-completion-in-region
    xref-show-xrefs-function      #'consult-xref
    xref-show-definitions-function #'consult-xref))

(use-package embark
  :straight t
  :bind*
  (("C-." . embark-act)
    ("C-;" . embark-dwim)
    ("C-h B" . embark-bindings))
  :config
  (setq prefix-help-command #'embark-prefix-help-command))

(use-package embark-consult
  :straight t
  :after (embark consult)
  :hook
  (embark-collect-mode . consult-preview-at-point-mode))

(use-package wgrep
  :straight t
  :hook (grep-mode . wgrep-setup)
  :custom
  (wgrep-auto-save-buffer t))

(use-package orderless
  :straight t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion))))
  (completion-pcm-leading-wildcard t)
  (orderless-matching-styles '(orderless-literal orderless-flex orderless-regexp)))

(use-package which-key
  :init (which-key-mode)
  :diminish which-key-mode
  :straight nil
  :custom
  (which-key-sort-order 'which-key-key-order-alpha)
  (which-key-side-window-max-width 0.333)
  (which-key-idle-delay 1.0)
  :config
  (which-key-setup-side-window-bottom))

(use-package magit
  :straight t
  :defer t
  :requires general
  :general
  (my/leader-keys
    "g s" '(magit-status :which-key "git status")
    "g r" '(my/magit-status-repository :which-key "git status repo")
    "g g" '(consult-git-grep :which-key "git grep")
    "g b" '(magit-blame-addition :which-key "git blame buffer")
    "g w l" '(magit-wip-log :which-key "magit wip log")
    "g w c" '(magit-wip-commit :which-key "magit wip commit")
    "d g" '(magit-diff-range :which-key "diff git range"))
  :custom
  (magit-display-buffer-function #'magit-display-buffer-fullframe-status-v1)
  (magit-save-repository-buffers nil)
  (magit-refresh-status-buffer nil)
  (git-commit-summary-max-length 50)
  (magit-repository-directories '(("~/workspace/" . 1)
                                   ("~/workspace/ah/" . 2)))
  :config
  (remove-hook 'server-switch-hook 'magit-commit-diff)
  (remove-hook 'with-editor-filter-visit-hook 'magit-commit-diff)
  ;; Forge inserts after "o" in magit-dispatch, removed in magit 4.x.
  ;; Plant a placeholder so forge's transient-insert-suffix can find it.
  (transient-append-suffix 'magit-dispatch "!"
    '("o" "" ignore))
  (magit-wip-mode)

  (defun my/magit-status-repository ()
    "Pick a repository from `magit-repository-directories' and open it in magit."
    (interactive)
    (let ((current-prefix-arg '(4)))
      (call-interactively #'magit-status))))

(use-package pyenv-mode
  :straight t
  :defer t
  :hook (python-ts-mode . pyenv-mode)
  :config
  (when (executable-find "pyenv")
    (add-to-list 'exec-path (expand-file-name "shims" (or (getenv "PYENV_ROOT") "~/.pyenv")))))

(use-package pyvenv :straight t :defer t)

(use-package apheleia
  :straight t
  :config
  (apheleia-global-mode +1)
  ;; make ruff the priority
  (add-to-list 'apheleia-mode-alist '(python-ts-mode . ruff))
  ;; lisp-indent runs emacs --batch and never sees buffer-local editorconfig
  ;; variables; replace it with an in-process formatter that copies
  ;; lisp-indent-offset from the original buffer before indenting
  ;; apheleia-indent-lisp-buffer copies indent-line-function etc. but not
  ;; lisp-indent-offset, so editorconfig's indent_size is ignored; extend it
  (cl-defun my/apheleia-lisp-indent (&key buffer scratch callback &allow-other-keys)
    (with-current-buffer scratch
      (emacs-lisp-mode)
      (setq-local lisp-indent-offset
        (buffer-local-value 'lisp-indent-offset buffer))
      (indent-region (point-min) (point-max)))
    (funcall callback))
  (setf (alist-get 'my-lisp-indent apheleia-formatters) #'my/apheleia-lisp-indent)
  (setf (alist-get 'emacs-lisp-mode apheleia-mode-alist) 'my-lisp-indent))

(use-package company
  :straight t
  :requires general
  :init (global-company-mode)
  :general
  (company-active-map
    "TAB"     'company-select-next
    "<tab>"   'company-select-next
    "C-w"     'backward-kill-word)
  :hook
  (git-commit-mode    . my/company-disable)
  (circe-channel-mode . my/company-disable)
  (circe-query-mode   . my/company-disable)
  :custom
  (company-idle-delay 0.0)
  (company-minimum-prefix-length 1)
  ;; LSP completion flows through capf; default backends load etags/semantic/bbdb
  ;; at startup for every buffer — skip them.
  (company-backends '(company-capf company-dabbrev))
  :config
  (defun my/company-disable ()
    "Disable company-mode in the current buffer."
    (company-mode -1)))

(use-package treesit-auto
  :straight t
  :custom
  (treesit-auto-install 'prompt)
  :config
  (global-treesit-auto-mode)
  ;; Cache treesit-auto--build-major-mode-remap-alist so emacsclient openings
  ;; (e.g. git commit) don't re-run treesit-language-available-p for every grammar.
  ;; Uses :unset sentinel so a nil return value is still cached correctly.
  ;; NOTE: cache is never invalidated during the session — if you install a new
  ;; grammar mid-session, reset it with (setq my/treesit-auto-remap-cache :unset).
  (defvar my/treesit-auto-remap-cache :unset)
  (defun my/treesit-auto-remap-cache-advice (orig &rest args)
    "Cache the result of `treesit-auto--build-major-mode-remap-alist'."
    (if (eq my/treesit-auto-remap-cache :unset)
      (setq my/treesit-auto-remap-cache (apply orig args))
      my/treesit-auto-remap-cache))
  (advice-add 'treesit-auto--build-major-mode-remap-alist :around
    #'my/treesit-auto-remap-cache-advice)
  ;; Pre-warm the cache shortly after startup so the first emacsclient hit is fast.
  (run-with-idle-timer 2 nil #'treesit-auto--build-major-mode-remap-alist))

(use-package lsp-mode
  :straight t
  :after company
  :requires (which-key company general)
  :hook ((python-ts-mode . lsp-deferred)
          (bash-ts-mode   . lsp-deferred)
          (go-ts-mode   . lsp-deferred)
          (lsp-mode    . lsp-enable-which-key-integration))
  :commands (lsp lsp-deferred)
  :general
  (my/leader-keys
    "c f" '(lsp-format-buffer :which-key "format")
    "c r" '(lsp-rename :which-key "rename")
    "c a" '(lsp-execute-code-action :which-key "code action")
    "c d" '(xref-find-definitions    :which-key "find definition")
    "c i" '(lsp-find-implementation :which-key "find implementation")
    "c t" '(lsp-find-type-definition :which-key "find type definition")
    "c h" '(lsp-describe-thing-at-point :which-key "hover doc")
    "c e" '(flymake-show-buffer-diagnostics :which-key "errors list"))
  :custom
  (lsp-completion-provider :capf)
  (lsp-idle-delay 0.5)
  (lsp-log-io nil)
  (lsp-ruff-ruff-args '("--preview"))
  (lsp-keep-workspace-alive nil)
  (lsp-auto-guess-root nil))

(use-package consult-lsp
  :straight t
  :requires (lsp-mode consult)
  :after lsp-mode
  :commands (consult-lsp-symbols consult-lsp-diagnostics consult-lsp-file-symbols))

(use-package lsp-ui
  :straight t
  :requires lsp-mode
  :hook (lsp-mode . lsp-ui-mode))

(use-package lsp-pyright
  :straight t
  :requires lsp
  :hook (python-ts-mode . my/lsp-pyright-setup)
  :after lsp-mode
  :config
  (defun my/lsp-pyright-setup ()
    "Load lsp-pyright for the current buffer."
    (require 'lsp-pyright)))

(use-package autoinsert
  :custom
  (auto-insert-query nil)
  :config
  (auto-insert-mode 1)
  (setq auto-insert-alist nil)
  (define-auto-insert '("\\.github/workflows/.*\\.yml\\'" . "GitHub Actions workflow")
    '(nil
       "name: " (skeleton-read "Workflow name: " "CI") \n
       \n
       "on:" \n
       > "push:" \n
       > > "branches: [main]" \n
       > "pull_request:" \n
       > > "branches: [main]" \n
       \n
       "jobs:" \n
       > (skeleton-read "Job name: " "ci") ":" \n
       > > "runs-on: ubuntu-latest" \n
       > > "steps:" \n
       > > > "- uses: actions/checkout@v4" \n
       > > > "- name: " _ \n)))

(use-package org-roam
  :straight t
  :commands (org-roam-node-find
              org-roam-node-insert
              org-roam-buffer-toggle
              org-roam-capture
              org-roam-dailies-goto-today
              org-roam-dailies-find-date)
  :hook (org-mode . org-roam-db-autosync-mode)
  :custom
  (org-roam-directory (expand-file-name "roam/" org-directory))
  (org-roam-file-exclude-regexp "journal/")
  (org-roam-node-display-template
    (concat "${title:*} ${private:2}" (propertize "${tags:40}" 'face 'org-tag)))
  :config

  (let ((roam-capture-dir (concat user-emacs-directory "org-captures/")))
    (setq org-roam-capture-templates
      `(("d" "default" plain "%?"
          :if-new (file+head "%(format-time-string \"%Y-%m-%d--%H-%M-%SZ--${slug}.org\" (current-time) t)"
                    ,(with-temp-buffer
                       (insert-file-contents (concat roam-capture-dir "roam-default-head.capture"))
                       (buffer-string)))
          :unnarrowed t)
         ("p" "private" plain "%?"
           :if-new (file+head "%(format-time-string \"%Y-%m-%d--%H-%M-%SZ--${slug}.org\" (current-time) t)"
                     ,(with-temp-buffer
			(insert-file-contents (concat roam-capture-dir "roam-default-private-head.capture"))
			(buffer-string)))
           :unnarrowed t)
         ("e" "encrypted" plain "%?"
           :if-new (file+head "%(format-time-string \"%Y-%m-%d--%H-%M-%SZ--${slug}.org.gpg\" (current-time) t)"
                     ,(with-temp-buffer
			(insert-file-contents (concat roam-capture-dir "roam-default-encrypted-head.capture"))
			(buffer-string)))
           :unnarrowed t))))

  (defun my/org-roam-node-insert-immediate (arg &rest args)
    (interactive "P")
    (let ((args (cons arg args))
           (org-roam-capture-templates
             (list (append (car org-roam-capture-templates)
                     '(:immediate-finish t)))))
      (apply #'org-roam-node-insert args)))

  (defun my/org-roam-protocol-focus-advice (orig &rest args)
    "Focus the Emacs frame when opening an org-roam protocol link."
    (x-focus-frame nil)
    (apply orig args))
  (advice-add 'org-roam-protocol-open-ref :around #'my/org-roam-protocol-focus-advice)
  (advice-add 'org-roam-protocol-open-file :around #'my/org-roam-protocol-focus-advice)

  (defun my/org-update-org-ids ()
    "Update all org ids."
    (interactive)
    (org-id-update-id-locations
      (directory-files-recursively
        org-roam-directory "\\.org$")))

  (defun my/org-roam-export-all ()
    "Re-exports all Org-roam files to Hugo markdown."
    (interactive)
    (require 'ox-extra nil t)
    (require 'ox-hugo nil t)
    (let ((files (mapcar #'car (org-roam-db-query [:select [file] :from files]))))
      (dolist (f files)
	(let ((buf (find-file-noselect f)))
          (with-current-buffer buf
            (when (and (my/org-roam-hugo-setupfile-p)
                    (not (my/org-roam-private-p)))
              (org-hugo-export-wim-to-md)))
          (unless (get-buffer-window buf)
            (kill-buffer buf))))))

  (defun my/org-roam-hugo-setupfile-p ()
    "Return t if the current Org buffer has a Hugo SETUPFILE keyword."
    (save-excursion
      (goto-char (point-min))
      (re-search-forward "^#\\+SETUPFILE:.*hugo" nil t)))

  (defun my/org-roam-private-p ()
    "Return t if the current Org buffer has #+PRIVATE: t."
    (save-excursion
      (goto-char (point-min))
      (re-search-forward "^#\\+PRIVATE:[ \t]*t\\([ \t]\\|$\\)" nil t)))

  (defun org-roam-node-private (node)
    "Return a marker if NODE is private.
     A node counts as private if its file is GPG-encrypted (checked via
    the filename, never decrypted) or its buffer has #+PRIVATE: t."
    (let ((file (org-roam-node-file node)))
      (if (or (string-suffix-p ".gpg" file)
            (with-temp-buffer
              (insert-file-contents-literally file nil 0 2000)
              (goto-char (point-min))
              (re-search-forward "^#\\+PRIVATE:[ \t]*t\\([ \t]\\|$\\)" nil t)))
        (propertize "P" 'face 'error)
        " "))))

(use-package org-journal
  :straight t
  :after org
  :commands (org-journal-new-entry
              org-journal-search
              org-journal-search-forever)
  :custom
  (org-journal-encrypt-journal t)
  (org-journal-file-format "%Y%m%d.org")
  (org-journal-date-format "%A, %m/%d/%Y"))

(use-package org
  :straight t
  :init
  ;; Set before org loads so keybindings referencing this variable never see it void.
  (setq org-directory (expand-file-name "~/workspace/org/"))
  ;; org-journal is deferred; autoinsert needs org-journal-dir at startup.
  (setq org-journal-dir (expand-file-name "journal/" org-directory))
  ;; Org is deferred, but auto-insert runs on find-file-hook before org-mode.
  ;; Register the .org template here (after autoinsert clears the alist).
  (defun my/org-journal-file-p ()
    "Return t if the current buffer is under `org-journal-dir'."
    (and buffer-file-name org-journal-dir
      (string-prefix-p
        (file-name-as-directory (expand-file-name org-journal-dir))
        (expand-file-name buffer-file-name))))
  (defun my/org-auto-insert ()
    (unless (or (my/org-journal-file-p)
              (string-match-p "/archived_" buffer-file-name)
              (and (fboundp 'org-roam-capture-p) (org-roam-capture-p)))
      (require 'org-id)
      (let* ((base (file-name-base buffer-file-name))
              (spaced (let (case-fold-search)
			(replace-regexp-in-string
                          "\\([[:lower:]]\\)\\([[:upper:]]\\)" "\\1 \\2"
                          (replace-regexp-in-string
                            "\\([[:upper:]]\\)\\([[:upper:]][0-9[:lower:]]\\)"
                            "\\1 \\2" base))))
              (title (string-join (mapcar #'capitalize
                                    (split-string spaced "[^[:word:]0-9]+"))
                       " ")))
        (insert ":PROPERTIES:\n"
          ":ID: " (org-id-new) "\n"
          ":END:\n"
          "#+TITLE: " (read-string "Title: " title) "\n"
          "#+SUBTITLE: " (read-string "Subtitle: " "") "\n"
          "#+AUTHOR: " (user-full-name) "\n"
          "#+EMAIL: " user-mail-address "\n"
          "#+DATE: <" (format-time-string "%F %a %R") ">\n\n"
          "#+HTML_DOCTYPE: xhtml5\n"
          "#+HTML_HTML5_FANCY:\n\n"
          "# Hugo config\n"
          "#+DRAFT: false\n"
          "#+HUGO_BASE_DIR: ~/workspace/blog\n"
          "#+HUGO_AUTO_SET_LASTMOD: t\n"
          "#+HUGO_CUSTOM_FRONT_MATTER: :summary " (read-string "Summary: " "") "\n\n"))))
  (define-auto-insert '("\\.org\\(\\.gpg\\)?\\'" . "Org template") #'my/org-auto-insert)
  :hook (org-mode . auto-fill-mode)
  :requires general
  :custom
  (org-attach-use-inheritance t)
  (org-log-done 'time)
  (org-clock-persist 'history)
  (org-archive-location ".archives/archived_%s::")
  (org-log-into-drawer t)
  (org-startup-indented t)
  (org-return-follows-link t)
  (org-agenda-inhibit-startup t)
  (org-blank-before-new-entry '((heading . auto) (plain-list-item . nil)))
  (org-todo-keywords '((sequence "CURRENT(u!)" "TODO(t!)" "WAIT(w@/!)" "NEXT(n!)" "PROJ(o!)" "|")
                        (sequence "READ(!)")
                        (sequence "|" "DONE(d!)" "CANCELED(c!)")))
  (org-todo-keyword-faces '(("CURRENT"  . "orange")
                             ("TODO"     . "systemRedColor")
                             ("READ"     . "systemOrangeColor")
                             ("HOLD"     . "indianRed")
                             ("WAIT"     . "salmon1")
                             ("PROJ"     . "systemYellowColor")))
  :general
  (general-define-key
    :states '(normal)
    :keymaps 'org-mode-map
    "RET" #'my/org-ret)
  (my/leader-keys
    "n a" '(org-agenda :which-key "agenda")
    "n l" '(org-store-link :which-key "store link")
    "n i" '(my/org-insert-link-dwim :which-key "insert link")
    "n f" '(my/org-find-file :which-key "find file")
    "n t" '(org-todo-list :which-key "todo list")
    "n v" '(my/org-open-cv :which-key "cv")
    "n s o" '(my/org-open-social :which-key "open social.org")
    "n w" '(:ignore t :which-key "work")
    "n w o" '(my/org-open-work-notes :which-key "open work notes")
    "n r f" '(org-roam-node-find :which-key "find node")
    "n r i" '(org-roam-node-insert :which-key "insert node")
    "n r b" '(org-roam-buffer-toggle :which-key "backlinks")
    "n r c" '(org-roam-capture :which-key "capture")
    "n r d" '(org-roam-dailies-goto-today :which-key "today's daily")
    "n r D" '(org-roam-dailies-find-date :which-key "find daily")
    "n j"   '(:ignore t :which-key "journal")
    "n j n" '(org-journal-new-entry :which-key "new journal entry")
    "n j s" '(org-journal-search-forever :which-key "search all journal")
    "n j r" '(org-journal-search :which-key "search ranged journal"))
  :config
  ;; org main moved `org-archive-tag' to org-archive.el, but org-cycle/org-fold
  ;; still reference it without requiring it.
  (require 'org-archive)
  (setq org-confirm-babel-evaluate nil)

  (defun my/org-load-extras ()
    "Load org-related extras on first visit to an Org buffer."
    (remove-hook 'org-mode-hook #'my/org-load-extras)
    (require 'orgit nil t)
    (require 'ox-extra nil t)
    (require 'ox-hugo nil t)
    (require 'verb nil t)
    (org-babel-do-load-languages 'org-babel-load-languages '((verb . t))))
  (add-hook 'org-mode-hook #'my/org-load-extras)

  (defun my/org-email-link-export (path _description _backend info)
    "Export email: links as the blog's obfuscating shortcode for Hugo."
    ;; ox-hugo passes 'md as BACKEND, so check the real one in INFO.
    (when (org-export-derived-backend-p (plist-get info :back-end) 'hugo)
      (format "{{< email address=\"%s\" >}}" path)))
  (org-link-set-parameters
    "email"
    :follow (lambda (path _) (browse-url (concat "mailto:" path)))
    :export #'my/org-email-link-export)

  (org-babel-do-load-languages
    'org-babel-load-languages
    '((shell . t) (python . t) (go . t) (gnuplot . t) (C . t)))

  (with-eval-after-load 'ox-publish
    (add-to-list 'org-publish-project-alist
      `("social"
         :base-directory ,(concat org-directory "refs/")
         :base-extension "org"
         :exclude ".*"
         :include ("social.org")
         :publishing-directory "~/workspace/blog/static/"
         :publishing-function org-publish-attachment)))

  (setq org-agenda-files
    (list (concat org-directory "work/ah.org.gpg")
      (concat org-directory "refs/todos.org.gpg")
      (concat org-directory "refs/notes.org.gpg"))
    bibtex-completion-bibliography (concat org-directory "/bibliography.bib")
    org-id-locations-file (concat org-directory "/.orgid")
    ob-async-no-async-languages-alist '("gnuplot" "mermaid"))
  (setq-default org-catch-invisible-edits 'smart)

  (setq org-agenda-custom-commands
    '(("w" "Work" alltodo "work"
        ((org-agenda-files (list (concat org-directory "work/ah.org.gpg")))
          (org-agenda-sorting-strategy '(priority-up effort-down)))
	("work.html"))
       ("p" "Personal" alltodo "personal"
         ((org-agenda-files (list (concat org-directory "refs/todos.org.gpg")))
           (org-agenda-sorting-strategy '(priority-up effort-down)))
	 ("todos.html"))))

  (defun my/org-ret ()
    "Follow link at point or fall back to `evil-ret'."
    (interactive)
    (if (org-in-regexp org-link-any-re)
      (org-open-at-point)
      (evil-ret)))

  (defun my/org-find-file (&optional file)
    "Find a file in `org-directory', or open FILE directly if given."
    (interactive)
    (if file
      (find-file (expand-file-name file org-directory))
      (let ((default-directory (file-name-as-directory (expand-file-name org-directory))))
        (call-interactively #'project-find-file))))

  (defun my/org-open-cv ()
    "Open the org CV file."
    (interactive)
    (my/org-find-file "cv/cv.org"))

  (defun my/org-open-social ()
    "Open the Org Social feed file."
    (interactive)
    (my/org-find-file "refs/social.org"))

  (defun my/org-open-work-notes ()
    "Open the work notes file."
    (interactive)
    (my/org-find-file "work/ah.org.gpg"))

  (defun my/org-insert-link-dwim ()
    "Like `org-insert-link' but with personal dwim preferences."
    (interactive)
    (let* ((point-in-link (org-in-regexp org-link-any-re 1))
            (clipboard-url (when (string-match-p "^http" (current-kill 0))
                             (current-kill 0)))
            (region-content (when (region-active-p)
                              (buffer-substring-no-properties (region-beginning)
                                (region-end)))))
      (cond ((and region-content clipboard-url (not point-in-link))
              (delete-region (region-beginning) (region-end))
              (insert (org-make-link-string clipboard-url region-content)))
        ((and clipboard-url (not point-in-link))
          (insert (org-make-link-string
                    clipboard-url
                    (read-string
                      "title: "
                      (with-current-buffer (url-retrieve-synchronously clipboard-url)
                        (dom-text
                          (car (dom-by-tag (libxml-parse-html-region
                                             (point-min)
                                             (point-max))
                                 'title))))))))
        (t (call-interactively 'org-insert-link))))))

(use-package org-capture
  :straight nil
  :requires general
  :general
  (my/leader-keys
    "n c" '(org-capture :which-key "capture"))
  :config
  (let ((capture-dir (concat user-emacs-directory "org-captures/")))
    (setq org-capture-templates
      `(("c" "Code" entry (file ,(concat org-directory "refs/code.org"))
          (file ,(concat capture-dir "code-snippet.capture")))
         ("i" "Inbox" entry (file+olp+datetree ,(concat org-directory "refs/inbox.org.gpg"))
           (file ,(concat capture-dir "inbox-snippet.capture")))
         ("s" "Social post" entry (file+headline ,(concat org-directory "refs/social.org") "Posts")
           (file ,(concat capture-dir "social-post.capture"))
           :empty-lines-before 1)
         ("b" "Blog post" entry (file+olp ,(concat org-directory "refs/blog.org") "Posts")
           (file ,(concat capture-dir "blog-post.capture")))
         ("n" "Note" entry (file+olp ,(concat org-directory "refs/notes.org.gpg") "Inbox")
           "* %?\nEntered on %U\n  %i\n  %a")
         ("t" "Todo" entry (file ,(concat org-directory "refs/todos.org.gpg"))
           "* TODO %?\n %i\n  %a")
         ("r" "Register new book" entry (file+olp ,(concat org-directory "refs/notes.org.gpg") "Books")
           (file ,(concat capture-dir "new-book.capture")))
         ("d" "Decision note" entry (file ,(concat org-directory "refs/decisions.org.gpg"))
           (file ,(concat capture-dir "decision.capture")))
         ("w" "Work TODO" entry (file+olp ,(concat org-directory "work/ah.org.gpg") "Tasks")
           (file ,(concat capture-dir "work-todo.capture")))))))

(use-package gnuplot
  :straight t
  :defer t
  :after org)

(use-package ob-go
  :straight t
  :defer t
  :after org)

(use-package orgit
  :straight t
  :defer t)

(use-package org-roam-ui
  :straight t
  :requires org-roam
  :after org-roam
  :custom
  (org-roam-ui-sync-theme t)
  (org-roam-ui-follow t)
  (org-roam-ui-update-on-save t)
  (org-roam-ui-open-on-start nil))

(use-package org-contrib
  :straight (:host github :repo "emacsmirror/org-contrib")
  :defer t)

(use-package ox-hugo
  :straight t
  :defer t
  :commands (org-hugo-export-to-md org-hugo-export-wdtree-to-md org-hugo-export-wim-to-md)
  :custom
  (org-hugo-default-static-subdirectory-for-externals "files")
  (org-hugo-external-file-extensions-allowed-for-copying
    '("jpg" "jpeg" "tiff" "png" "svg" "gif"
       "mp4" "pdf" "odt" "doc" "ppt" "xls"
       "docx" "pptx" "xlsx" "zip"))
  :config
  (require 'ox-extra nil t)
  (defun my/org-hugo-drop-attach-tag (tag-list _info)
    "Remove org-attach's ATTACH tag from ox-hugo heading/front matter tags."
    (cl-remove "ATTACH" tag-list :test #'string=))
  (add-to-list 'org-hugo-tag-processing-functions #'my/org-hugo-drop-attach-tag))

(use-package direnv
  :defer t
  :hook (after-init . direnv-mode))

(use-package restart-emacs
  :straight t
  :requires general
  :commands restart-emacs
  :general
  (my/leader-keys
    "e R" '(restart-emacs :which-key "restart emacs")))

(use-package code-stats
  :defer t
  :straight t
  :hook (kill-emacs . my/code-stats-sync-on-exit)
  :config
  (setq code-stats-token (auth-source-pick-first-password :host "codestats.net"))
  (defun my/code-stats-sync-on-exit ()
    "Sync code-stats and wait for completion before Emacs exits."
    (code-stats-sync :wait))
  (defun my/code-stats-enable ()
    "Enable code-stats-mode in the current buffer."
    (code-stats-mode 1))
  (define-globalized-minor-mode my-global-code-stats-mode code-stats-mode
    my/code-stats-enable)
  (my-global-code-stats-mode)
  (run-with-idle-timer 30 t #'code-stats-sync))

(use-package autorevert
  :ensure nil
  :hook (after-init . global-auto-revert-mode)
  :custom
  (auto-revert-interval 1)
  (auto-revert-use-notify t)
  (auto-revert-verbose nil))

(use-package project
  :ensure nil
  :requires general
  :hook (find-file . my/project-remember-current)
  :general
  (my/leader-keys
    "p p" '(my/project-switch-in-tab :which-key "switch project")
    "p f" '(project-find-file :which-key "find file")
    "p k" '(project-kill-buffers :which-key "kill buffers")
    "p c" '(project-compile :which-key "compile project")
    "p g" '(consult-ripgrep :which-key "grep files")
    "p b" '(consult-project-buffer :which-key "project buffers")
    "p s" '(my/consult-rg-project :which-key "search project"))
  :custom
  ;; Treat directories containing these files as sub-project roots, so
  ;; monorepo sub-packages each get their own lsp workspace rather than
  ;; sharing the git root.
  (project-vc-extra-root-markers '("pyrightconfig.json" ".venv"))
  :config
  (setq project-switch-commands '((project-find-file "Find file" ?f)
                                   (magit-project-status "Magit" ?m)
                                   (my/consult-rg-project "Ripgrep" ?g)
                                   (project-eshell "Eshell" ?e)))
  (dolist (proj '("~/workspace/dotfiles/"
                   "~/workspace/terraform/"
                   "~/workspace/blog/"
                   "~/workspace/org/"
                   "~/workspace/org/refs/"))
    (project-remember-project (list 'vc 'Git proj)))

  (defun my/project-switch-in-tab (dir)
    "Switch to the tab for project DIR, creating it on first visit."
    (interactive (list (funcall project-prompter)))
    (let* ((name (file-name-nondirectory (directory-file-name dir)))
            (tab-exists (tab-bar--tab-index-by-name name)))
      (tab-bar-switch-to-tab name)
      (unless tab-exists
        (project-switch-project dir))))

  (defun my/project-remember-current ()
    (when-let* ((proj (project-current)))
      (project-remember-project proj)))

  (defun my/consult-rg-project ()
    "Run consult-ripgrep from the current project root."
    (interactive)
    ;; consult-customize looks options up by this-command, which is
    ;; project-switch-project when called from its dispatch menu.
    (let ((this-command #'consult-ripgrep))
      (consult-ripgrep (project-root (project-current t))))))

(use-package emacs
  :ensure nil
  :requires general
  :bind (("C-w" . backward-kill-word)
	  ("C-c C-x k" . kill-current-buffer)
	  ("<escape>" . keyboard-quit)
	  ("M-z" . zap-up-to-char))
  :hook
  ((emacs-startup . my/emacs-startup-message)
    (after-save . executable-make-buffer-file-executable-if-script-p)
    (before-save . delete-trailing-whitespace)
    (after-init . my/enable-global-modes)
    (after-init . my/start-emacs-server)
    (find-file . my/disable-backup-for-gpg))
  :general
  (my/leader-keys
    "f D" '(my/delete-current-file :which-key "delete file")
    "f C" '(my/copy-current-file :which-key "copy file")
    "f M" '(my/move-current-file :which-key "move file")
    "f p" '(my/copy-current-file-path :which-key "copy file path")
    "f"   '(:ignore t :which-key "files")
    "i"   '(:ignore t :which-key "irc")
    "s"   '(:ignore t :which-key "search")
    "s l" '(:ignore t :which-key "search links")
    "c"   '(:ignore t :which-key "code")
    "n"   '(:ignore t :which-key "org")
    "n r" '(:ignore t :which-key "roam")
    "g"   '(:ignore t :which-key "git")
    "g w" '(:ignore t :which-key "git wip")
    "b"   '(:ignore t :which-key "buffers")
    "l"   '(:ignore t :which-key "llm")
    "b k" '(kill-buffer :which-key "kill buffer")
    "b s" '(save-buffer :which-key "save buffer")
    "b l" '(ibuffer-list-buffers :which-key "list buffers")
    "b n" '(next-buffer :which-key "next buffer")
    "b p" '(prev-buffer :which-key "prev buffer")
    "b r" '(revert-buffer :which-key "revert buffer")
    "w"   '(:ignore t :which-key "windows")
    "w s" '(split-window-below :which-key "split horizontal")
    "w v" '(split-window-right :which-key "split vertical")
    "w k" '(delete-window :which-key "close window")
    "p"   '(:ignore t :which-key "project")
    "t"   '(:ignore t :which-key "toggle")
    "t b" '(my/big-font-mode :which-key "big font")
    "q"   '(:ignore t :which-key "quit")
    "e r" '(my/reload-init :which-key "reload config")
    "h"   '(:ignore t :which-key "help")
    "h m" '(describe-mode :which-key "describe mode")
    "h M" '(describe-minor-mode :which-key "describe minor mode")
    "h i" '(info :which-key "info")
    "o"   '(:ignore t :which-key "open")
    "o d" '(my/open-dotfiles :which-key "dotfiles")
    "o t" '(my/open-terraform :which-key "terraform")
    "o b" '(my/open-blog :which-key "blog")
    "o n" '(my/open-org :which-key "org")
    "SPC" '(my/find-file :which-key "find file")
    "j"   '(:ignore t :which-key "jump")
    "j w" '(webjump :which-key "webjump")
    "d"   '(:ignore t :which-key "diff")
    "d d" '(my/diff-current-buffer :which-key "diff buffer")
    "d s" '(diff-buffer-with-file :which-key "diff with file"))
  :custom
  (display-line-numbers-type t)
  (gc-cons-threshold 100000000)              ; 100 mb
  (backup-directory-alist `(("." . ,(expand-file-name "saves/backups/" user-emacs-directory))))
  ;; Renaming fails for root-owned files opened via /sudo:: since the backup dir is local.
  (backup-by-copying t)
  (auto-save-file-name-transforms `((".*" ,(expand-file-name "saves/auto-saves/" user-emacs-directory) t)))
  (custom-file (locate-user-emacs-file "custom.el"))
  (uniquify-buffer-name-style 'forward)
  (ring-bell-function 'ignore)
  (inhibit-startup-screen t)
  (cursor-type 'bar)
  (auth-sources '("~/.authinfo" "~/.authinfo.gpg" "~/.netrc"))
  (enable-recursive-minibuffers t)
  (undo-limit 67108864)                      ; 64mb
  (undo-strong-limit 100663296)              ; 96mb
  (undo-outer-limit 1006632960)              ; 960mb
  (lock-file-name-transforms '((".*" "~/.emacs.d/locks/" t)))
  (use-dialog-box nil)
  :config
  (defun my/emacs-startup-message ()
    "Restore file-name-handler-alist and print startup time."
    (setq file-name-handler-alist my/file-name-handler-alist)
    (message "Emacs loaded in %s with %d garbage collections."
      (format "%.2f seconds"
        (float-time (time-subtract after-init-time before-init-time)))
      gcs-done))

  (when (eq system-type 'darwin)
    (defun my/close-frame (&optional arg)
      "Prompt to save the current buffer, then close this frame."
      (interactive "P")
      (let ((buf (current-buffer)))
        (condition-case nil
          (progn
            (save-some-buffers
              arg (lambda () (eq (current-buffer) buf)))
            (delete-frame))
          (quit nil))))

    ;; disable CMD-T if on osx, which opens the menu-set-font
    (global-set-key (kbd "s-t") #'ignore)
    (global-set-key (kbd "s-w") #'my/close-frame))

  (defun my/open-dotfiles ()
    "Open dotfiles repository in magit."
    (interactive) (magit-status "~/workspace/dotfiles/"))
  (defun my/open-terraform ()
    "Open terraform repository in magit."
    (interactive) (magit-status "~/workspace/terraform/"))
  (defun my/open-blog ()
    "Open blog repository in magit."
    (interactive) (magit-status "~/workspace/blog/"))
  (defun my/open-org ()
    "Open org repository in magit."
    (interactive) (magit-status "~/workspace/org/"))
  (defun my/find-file ()
    "Find file in project if in one, otherwise prompt globally."
    (interactive)
    (if (project-current)
      (project-find-file)
      (call-interactively #'find-file)))

  ;; disable bidirectional text scanning (right to left)
  (setq-default bidi-display-reordering 'left-to-right
    bidi-paragraph-direction 'left-to-right
    ;; dont render cursors in non-focussed windows
    cursor-in-non-selected-windows nil)
  (set-face-attribute 'default nil
    :height (if (eq system-type 'gnu/linux) 90 130)
    :family "Hack Nerd Font")
  (setopt use-short-answers t)
  (unless (memq (frame-parameter nil 'fullscreen) '(maximized fullboth))
    (toggle-frame-maximized))

  (dolist (mode '(menu-bar-mode
		   scroll-bar-mode
		   tool-bar-mode))
    (funcall mode -1))

  (defun my/start-emacs-server ()
    (unless noninteractive
      (require 'server)
      (unless (eq (server-running-p) t)
        (server-start))))

  (defun my/enable-global-modes ()
    "Enable global minor modes after init."
    (dolist (mode '(display-time-mode
                     display-battery-mode
                     global-hl-line-mode
                     save-place-mode
                     recentf-mode
                     column-number-mode
                     global-display-line-numbers-mode))
      (funcall mode 1)))

  ;; for emacs lock files
  (make-directory "~/.emacs.d/locks" t)
  (make-directory (expand-file-name "saves/auto-saves/" user-emacs-directory) t)

  (defun my/disable-backup-for-gpg ()
    (when (and buffer-file-name (string-match-p "\\.gpg\\'" buffer-file-name))
      (setq-local make-backup-files nil)
      (setq-local auto-save-default nil)
      (setq-local create-lockfiles nil)))

  (setq read-process-output-max (* 4 1024 1024) ; 4MB
    inhibit-compacting-font-caches t
    ;; skip fontification during input. this defers fontification until we stop typing
    redisplay-skip-fontification-on-input t
    bidi-inhibit-bpa t
    ;; dont render cursors in non-focussed windows
    highlight-nonselected-windows nil
    ;; save the Clipboard Before Killing
    save-interprogram-paste-before-kill t
    ;; no Duplicates in the Kill Ring
    kill-do-not-save-duplicates t
    display-line-numbers-type 'relative
    display-line-numbers-current-absolute nil
    initial-buffer-choice "~/workspace")

  (global-display-line-numbers-mode +1)

  (when (file-exists-p custom-file)
    (load custom-file))

  ;; Automatically create missing parent directories when visiting a file,
  ;; suppressing the "Use M-x make-directory" prompt.
  (defun my/create-missing-parent-dirs ()
    "Create missing parent directories when visiting a new file."
    (make-directory (file-name-directory buffer-file-name) t)
    nil)
  (add-to-list 'find-file-not-found-functions #'my/create-missing-parent-dirs)

  (defvar my/big-font-mode nil "Non-nil when big font mode is active.")
  (defvar my/normal-font-height 140 "Default font height.")
  (defvar my/big-font-height 200 "Font height for big font mode.")

  (defun my/big-font-mode ()
    "Toggle between normal and big font size."
    (interactive)
    (setq my/big-font-mode (not my/big-font-mode))
    (set-face-attribute 'default nil
      :height (if my/big-font-mode
                my/big-font-height
                my/normal-font-height))
    (message "Big font mode %s" (if my/big-font-mode "enabled" "disabled")))

  (defvar my/hack-local-variables-running nil)
  (defun my/hack-local-variables-once (orig &rest args)
    "Prevent `hack-local-variables' from running recursively."
    (unless my/hack-local-variables-running
      (let ((my/hack-local-variables-running t))
        (apply orig args))))
  (advice-add 'hack-local-variables :around #'my/hack-local-variables-once)

  (defun my/diff-current-buffer ()
    (interactive)
    (ediff-buffers (current-buffer)
      (read-buffer "Ediff with buffer: " nil t)))

  (defun my/reload-init ()
    "Reload init.el in the current Emacs session."
    (interactive)
    (load-file user-init-file)
    (message "init.el reloaded"))

  (defun my/copy-current-file-path ()
    "Copy the current buffer's file path (or Dired file at point) to the kill ring."
    (interactive)
    (let ((path (or (buffer-file-name)
                  (when (derived-mode-p 'dired-mode)
                    (or (dired-get-filename nil t)
                      (expand-file-name default-directory))))))
      (unless path (user-error "Buffer is not visiting a file"))
      (kill-new path)
      (message "%s" path)))

  (defun my/delete-current-file ()
    "Delete the file the current buffer is visiting and kill the buffer."
    (interactive)
    (let ((file (buffer-file-name)))
      (unless file (user-error "Buffer is not visiting a file"))
      (when (yes-or-no-p (format "Delete %s? " file))
        (delete-file file t)
        (kill-buffer))))

  (defun my/copy-current-file (dest)
    "Copy the file the current buffer is visiting to DEST and open it."
    (interactive (list (read-file-name "Copy to: " default-directory)))
    (let ((file (buffer-file-name)))
      (unless file (user-error "Buffer is not visiting a file"))
      (copy-file file dest)
      (find-file dest)))

  (defun my/move-current-file (dest)
    "Move (rename) the file the current buffer is visiting to DEST."
    (interactive (list (read-file-name "Move to: " default-directory)))
    (let ((file (buffer-file-name)))
      (unless file (user-error "Buffer is not visiting a file"))
      (rename-file file dest t)
      (set-visited-file-name dest t t)))

  (defun my/sudo-current-buffer ()
    (interactive)
    (find-alternate-file (concat "/sudo::" buffer-file-name)))

  ;; load custom chezmoi applied configuration
  (load (expand-file-name "chezmoi.el" user-emacs-directory) t)

  (let ((elisp-dir (expand-file-name "elisp" user-emacs-directory)))
    (when (file-directory-p elisp-dir)
      (add-to-list 'load-path elisp-dir)
      (dolist (file (directory-files-recursively elisp-dir "\\.el\\'"))
	(load file nil t)))))

(use-package dumb-jump
  :straight t
  :custom
  (dumb-jump-prefer-searcher 'rg)
  (xref-show-definitions-function #'consult-xref)
  :config
  (add-hook 'xref-backend-functions #'dumb-jump-xref-activate))

(use-package elisp-mode
  :straight nil
  :general
  (my/leader-keys
    :keymaps '(emacs-lisp-mode-map lisp-interaction-mode-map)
    "c h" '(eldoc-doc-buffer :which-key "hover doc")))

(use-package epa
  :ensure nil
  :config
  (setq epa-armor t
    epa-file-select-keys 'never
    epg-pinentry-mode 'ask
    epa-file-encrypt-to user-encryption-key))

(use-package terraform-mode
  :straight t
  :mode "\\.tf\\'")

(use-package yaml-mode
  :straight t
  :mode ("\\.yaml\\'" "\\.yml\\'"))

(use-package json-mode
  :straight t
  :mode "\\.json\\'")

(use-package markdown-mode
  :straight t
  :mode ("\\.md\\'" . gfm-mode))

(use-package dockerfile-mode
  :straight t
  :mode ("\\Dockerfile\\'" . dockerfile-mode))

(use-package sh-script
  :ensure nil
  :mode (("\\.sh\\'"    . bash-ts-mode)
          ("\\.zsh\\'"   . bash-ts-mode)
          ("\\.bash\\'"  . bash-ts-mode)
          ("/\\.zshrc\\'" . bash-ts-mode)
          ("/\\.bashrc\\'" . bash-ts-mode)))

(use-package python
  :mode ("\\.py\\'" . python-ts-mode)
  :init
  ;; python-ts-mode is deferred, but auto-insert runs on find-file-hook first.
  (defun my/python-file-header ()
    (insert "# Author: " (user-full-name) " <" user-mail-address ">\n")
    (insert "# Created at <" (format-time-string "%F %a %R") ">\n")
    (insert "\n"))
  (define-auto-insert '("\\.py\\'" . "Python template")
    '(nil (my/python-file-header) _))
  (define-auto-insert '("__main__\\.py\\'" . "Python __main__ template")
    '(nil
       (my/python-file-header)
       \n
       "def main() -> None:" \n
       > _ \n
       > "..." \n
       "\n\nif __name__ == \"__main__\":\n    main()\n"))
  :hook (python-ts-mode . my/python-maybe-activate-venv)
  :config
  (defun my/python-fmt ()
    (interactive)
    (let ((default-directory (or (when-let* ((proj (project-current)))
                                   (project-root proj))
			       default-directory)))
      (async-shell-command "uv run task fmt" "*python-fmt*" "*python-fmt-stderr*")))

  (defun my/python-ruff ()
    (interactive)
    (let ((default-directory (or (when-let* ((proj (project-current)))
                                   (project-root proj))
			       default-directory)))
      (async-shell-command "uv run ruff format --check ." "*python-ruff*" "*python-ruff-stderr*")))

  (defun my/python-test ()
    (interactive)
    (let ((default-directory (or (when-let* ((proj (project-current)))
                                   (project-root proj))
			       default-directory)))
      (async-shell-command "uv run task test" "*python-test*" "*python-test-stderr*")))

  (defun my/python-types ()
    (interactive)
    (let ((default-directory (or (when-let* ((proj (project-current)))
                                   (project-root proj))
			       default-directory)))
      (async-shell-command "uv run task check_types" "*python-types*" "*python-test-stderr*")))

  (defun my/python-activate-venv ()
    (interactive)
    (let* ((root (or (when-let* ((proj (project-current)))
		       (project-root proj))
                   default-directory))
            (venv (expand-file-name ".venv" root)))
      (pyvenv-activate venv)))

  (defvar my/python-last-project nil
    "Project root for which a venv was last activated.")

  (defun my/python-maybe-activate-venv (&optional _frame)
    "Activate .venv when the current buffer belongs to a Python project.
    Walks up from the buffer file toward the project root to find the
    nearest sub-project venv, handling monorepos."
    (when-let* ((file (buffer-file-name))
                 (proj (project-current))
                 (root (file-name-as-directory (expand-file-name (project-root proj)))))
      (let ((dir (file-name-as-directory (expand-file-name (file-name-directory file)))))
        (while (and dir (string-prefix-p root dir))
          (let ((venv (expand-file-name ".venv" dir)))
            (if (and (file-directory-p venv)
                  (file-exists-p (expand-file-name "pyproject.toml" dir)))
              (progn
                (unless (equal venv my/python-last-project)
                  (setq my/python-last-project venv)
                  (pyvenv-activate venv))
                (setq dir nil))
              (setq dir (if (string= dir root)
                          nil
                          (file-name-directory (directory-file-name dir)))))))))))

(use-package kubernetes
  :straight (:host github :repo "kubernetes-el/kubernetes-el" :tag "0.19.0")
  :commands (kubernetes-overview)
  :custom
  (kubernetes-poll-frequency 3600)
  (kubernetes-redraw-frequency 3600))

(use-package kubernetes-evil
  :straight t
  :requires (evil kubernetes)
  :after kubernetes)

(use-package helpful
  :straight t
  :bind
  (("C-h f" . helpful-callable)
    ("C-h v" . helpful-variable)
    ("C-h k" . helpful-key)
    ("C-h x" . helpful-command)
    ("C-c C-d" . helpful-at-point)
    ("C-h F" . helpful-function))
  :general
  (my/leader-keys
    "h k" '(helpful-key :which-key "describe key")
    "h v" '(helpful-variable :which-key "describe variable")
    "h f" '(helpful-function :which-key "describe function")
    "h c" '(helpful-command :which-key "describe command")))

(use-package osx-lib
  :if (eq system-type 'darwin)
  :straight t)

(use-package pkgbuild-mode
  :if (eq system-type 'gnu/linux)
  :straight t)

(use-package circe
  :straight t
  :defer t
  :hook
  ((circe-channel-mode . enable-lui-autopaste)
    (circe-channel-mode . my/circe-use-default-completion)
    (circe-query-mode   . my/circe-use-default-completion)
    (circe-chat-mode    . my/circe-prompt))
  :general
  (my/leader-keys
    "i c" '(my/irc :which-key "connect to irc")
    "i a" '(my/irc-admin :which-key "connect to soju admin")
    "i s" '(my/circe-switch-channel :which-key "switch irc channel"))
  :config
  (defun my/fetch-password (&rest params)
    (require 'auth-source)
    (let ((match (car (apply #'auth-source-search params))))
      (if match
        (let ((secret (plist-get match :secret)))
          (if (functionp secret)
	    (funcall secret)
            secret))
        (error "Password not found for %S" params))))

  (defun my/irccloud-password (server)
    (my/fetch-password :user "seds" :host "bouncer-irc" :port 6667))

  (require 'lui-autopaste)

  ;; consult-completion-in-region is set globally but causes the buffer to
  ;; jump/scroll as the popup resizes with each candidate list.  Use the
  ;; default completion--in-region locally so circe-use-cycle-completion
  ;; can cycle silently without opening a minibuffer popup.
  (defun my/circe-use-default-completion ()
    (setq-local completion-in-region-function #'completion--in-region))

  (defun my/circe-prompt ()
    (lui-set-prompt
      (concat (propertize (concat (buffer-name) ">")
		'face 'circe-prompt-face)
        " ")))

  ;; Nick colorization
  (enable-circe-color-nicks)
  (setq circe-color-nicks-everywhere t)

  (circe-set-display-handler "353" 'circe-display-ignore)
  (circe-set-display-handler "366" 'circe-display-ignore)

  (defun circe-command-WHO (&optional target)
    (interactive)
    (let ((target (if (string-blank-p (or target ""))
                    circe-chat-target
                    (string-trim target))))
      (if (not target)
        (circe-display-server-message "No target for current buffer")
        (irc-send-raw (circe-server-process) (concat "WHO " target)))))
  (defalias 'circe-command-NAMES #'circe-command-WHO)

  ;; Right-aligned fixed-width nick column
  (defvar my/circe-nick-column 8
    "Max nick width; nicks longer than this are truncated.")

  (defun my/lui-format-pad-nick (args)
    "Format :nick in ARGS as <nick> left-aligned in a fixed column.
Nicks longer than `my/circe-nick-column' are truncated.
Handles both (lui-format fmt :key val ...) and (lui-format fmt \\='(:key val ...))
since circe-display passes the plist as a single wrapped list."
    (let* ((fmt  (car args))
            (rest (cdr args))
            ;; circe-display calls (lui-format fmt '(:nick ...)) — unwrap that
            (wrapped   (and (= 1 (length rest)) (listp (car rest))))
            (keywords  (if wrapped (car rest) rest))
            (nick      (plist-get keywords :nick)))
      (if nick
        (let* ((nick-trimmed (if (> (length nick) my/circe-nick-column)
			       (substring nick 0 my/circe-nick-column)
			       nick))
                (wrapped-nick (format "<%s>" nick-trimmed))
                (pad    (max 0 (- (+ my/circe-nick-column 2) (length wrapped-nick))))
                (padded (concat wrapped-nick (make-string pad ?\s)))
                (new-kw (plist-put (copy-sequence keywords) :nick padded)))
          (if wrapped
            (list fmt new-kw)
            (cons fmt new-kw)))
        args)))

  (advice-add 'lui-format :filter-args #'my/lui-format-pad-nick)

  (defvar my/circe-time-stamp-format "[%H:%M:%S] "
    "Timestamp format prepended to each message.")

  ;; Prepend the timestamp inside lui-insert, BEFORE lui calls fill-region.
  ;; lui's built-in 'left timestamp is added AFTER fill, so continuation lines
  ;; don't account for the timestamp width and body alignment breaks.
  ;; By injecting it here, fill-region sees the complete line and wraps correctly.
  (defun my/lui-insert-with-timestamp (orig-fn str &optional not-tracked)
    (funcall orig-fn
      (concat (format-time-string my/circe-time-stamp-format) str)
      not-tracked))
  (advice-add 'lui-insert :around #'my/lui-insert-with-timestamp)

  ;; circe-nick-color-mapping accumulates every nick ever seen and is never
  ;; pruned.  Clear it on GC so it doesn't balloon to hundreds of KiB.
  (defun my/circe-prune-nick-colors ()
    (when (and (boundp 'circe-nick-color-mapping)
            (> (hash-table-count circe-nick-color-mapping) 500))
      (clrhash circe-nick-color-mapping)))
  (add-hook 'post-gc-hook #'my/circe-prune-nick-colors)

  (advice-add 'circe-display-CHGHOST :override #'ignore)

  (setq circe-ignore-list '("Re-join:" "Quit: ")
    circe-reduce-lurker-spam t
    circe-format-server-lurker-activity ""
    circe-highlight-nick-type 'message
    lui-time-stamp-position nil  ; disabled — injected in lui-insert above
    lui-fill-type (make-string (+ (length my/circe-time-stamp-format)
				 my/circe-nick-column 3) ?\s)
    lui-fill-column 120
    circe-format-server-topic "*** Topic change by {userhost}: {topic-diff}"
    circe-format-say "{nick} {body}"
    circe-format-self-say "{nick} {body}"
    circe-use-cycle-completion t
    circe-network-options
    '(("soju"
	:nick "seds"
	:user "seds/libera@emacs"
	:port 6667
	:host "bouncer-irc"
	:channels (:after-auth "#emacs")
	:pass my/irccloud-password)
       ;; bouncer control connection (BouncerServ only, no network)
       ("soju-admin"
	 :nick "seds"
	 :user "seds"
	 :port 6667
	 :host "bouncer-irc"
	 :pass my/irccloud-password)))

  (defun my/circe-switch-channel ()
    "Switch to an open Circe channel or query buffer via completing-read."
    (interactive)
    (let* ((bufs (seq-filter (lambda (b)
			       (with-current-buffer b
                                 (derived-mode-p 'circe-channel-mode
                                   'circe-query-mode)))
                   (buffer-list)))
            (names (mapcar #'buffer-name bufs))
            (choice (completing-read "IRC channel: " names nil t)))
      (switch-to-buffer choice)))

  (defun my/irc ()
    "Connect to IRC in its own tab"
    (interactive)
    (tab-bar-switch-to-tab "irc")
    (circe "soju"))

  (defun my/irc-admin ()
    "Connect to the soju bouncer for admin work (BouncerServ)"
    (interactive)
    (circe "soju-admin"))

  )

(use-package editorconfig
  :straight t
  :config
  (editorconfig-mode 1))

(use-package go-mode
  :straight t
  :mode ("\\.go\\'" . go-ts-mode))

(use-package link-hint
  :straight t
  :general
  (my/leader-keys
    "s l o" '(link-hint-open-link :which-key "open link")
    "s l c" '(link-hint-copy-link :which-key "copy link")
    "s l a" '(link-hint-copy-all-links :which-key "copy all links")))

(use-package gnus
  :ensure nil
  :defer t
  :hook (gnus-article-prepare . my/gnus-select-article-window)
  :custom
  (gnus-select-method '(nnimap "fastmail"
                         (nnimap-address "imap.fastmail.com")
                         (nnimap-server-port 993)
                         (nnimap-stream ssl)))
  (gnus-secondary-select-methods nil)
  (smtpmail-smtp-server "smtp.fastmail.com")
  (smtpmail-smtp-service 587)
  (smtpmail-stream-type 'starttls)
  (send-mail-function #'smtpmail-send-it)
  (message-send-mail-function #'smtpmail-send-it)
  (gnus-use-cache t)
  (gnus-read-active-file 'some)
  (nnmail-expiry-target "nnimap+fastmail:Trash")
  (nnmail-expiry-wait 'immediate)
  (gnus-fetch-old-headers nil)
  (mm-discouraged-alternatives '("text/html" "text/richtext"))
  (gnus-message-archive-group "nnimap+fastmail:Sent")
  (mail-user-agent 'gnus-user-agent)
  (gnus-summary-line-format "%U%R%z %(%&user-date;%) %-15,15f %B%S\n")
  (gnus-user-date-format-alist '((t . "%Y-%m-%d %H:%M")))
  (nnml-directory (expand-file-name "gnus/mail" user-emacs-directory))
  (message-directory (expand-file-name "gnus/mail" user-emacs-directory))
  :config
  (defun my/gnus-select-article-window ()
    "Select the article buffer window."
    (select-window (get-buffer-window gnus-article-buffer)))
  (defun my/gnus-archive-article ()
    "Move the current article to the Fastmail archive."
    (interactive)
    (gnus-summary-move-article nil "nnimap+fastmail:Archive"))
  (define-key gnus-summary-mode-map (kbd "A") #'my/gnus-archive-article))

(use-package message
  :straight nil
  :hook (message-mode . auto-fill-mode)
  :custom
  (message-signature "    Ben Mezger\n"))

(use-package deft
  :straight t
  :commands (deft)
  :general
  (my/leader-keys
    "n d" '(deft :which-key "deft"))
  :config
  (setq deft-extensions '("txt" "tex" "org")
    deft-directory org-directory
    deft-ignore-file-regexp "/\\.venv/"
    deft-recursive t
    deft-use-filename-as-title t))

(use-package forge
  :after magit
  :defer t
  :straight t
  :config
  (transient-remove-suffix 'magit-dispatch "o"))

(use-package hl-todo
  :straight t
  :init
  (global-hl-todo-mode))

(use-package gptel
  :straight (:host github :repo "karthink/gptel" :nonrecursive t)
  :general
  (my/leader-keys
    "l s" '(my/gptel-send-with-model :which-key "send (pick model)")
    "l c" '(gptel :which-key "chat")
    "l m" '(gptel-menu :which-key "menu")
    "l a" '(gptel-add :which-key "add buffer to context")
    "l r" '(gptel-rewrite :which-key "rewrite"))
  (general-define-key
    :keymaps 'gptel-mode-map
    "C-c C-c" 'my/gptel-send-with-model
    "C-c m" 'my/gptel-set-model
    "C-c k" 'gptel-abort
    "C-c p" 'gptel-system-prompt
    "C-c t" 'gptel-tools
    "C-c x" 'gptel-context-remove-all
    "C-c f" 'gptel-context-add-file)
  (general-define-key
    :states 'normal
    :keymaps 'gptel-mode-map
    "[[" 'gptel-beginning-of-response
    "]]" 'gptel-end-of-response)
  :custom-face
  ;; do not highlight buffer when adding to context
  (gptel-context-highlight-face
    ((t (:background unspecified :foreground unspecified :inherit unspecified))))
  :config
  (setq gptel-stream nil)
  (defun my/gptel-read-model ()
    (let ((models (cl-loop for (name . backend) in gptel--known-backends
                    nconc (cl-loop for model in (gptel-backend-models backend)
                            collect (cons (format "%s:%s" name model)
                                      (cons backend model))))))
      (cdr (assoc (completing-read "Model: " models nil t) models))))

  (defun my/gptel-set-model ()
    (interactive)
    (let ((choice (my/gptel-read-model)))
      (setq-local gptel-backend (car choice)
        gptel-model (cdr choice))
      (force-mode-line-update)))

  (defun my/gptel-send-with-model (&optional arg)
    (interactive "P")
    (let* ((choice (my/gptel-read-model))
            (gptel-backend (car choice))
            (gptel-model (cdr choice)))
      (gptel-send arg))
    (evil-normal-state))
  (defun my/gptel-separate-response (_beg end)
    (save-excursion
      (goto-char end)
      (unless (or (eobp) (looking-at-p "\n\n"))
        (insert (if (eolp) "\n" "\n\n")))))
  (defun my/gptel-fill-response (beg end)
    (when (and (derived-mode-p 'text-mode) (< beg end))
      (save-restriction
        (narrow-to-region beg end)
        (fill-region (point-min) (point-max)))))
  (add-hook 'gptel-post-response-functions #'my/gptel-separate-response -20)
  (add-hook 'gptel-post-response-functions #'my/gptel-fill-response -10)
  (add-hook 'gptel-post-response-functions 'gptel-end-of-response)

  (setq gptel-backend (gptel-make-ollama "Lenin Ollama"
			:host "lenin.local:11434"
			:stream t
			:models '(qwen2.5-coder:7b
                                   deepseek-r1:latest
                                   deepseek-coder:latest
                                   codestral:latest))
    gptel-model 'qwen2.5-coder:7b)
  (gptel-make-gh-copilot "Copilot Individual")
  (gptel-make-gh-copilot "Copilot Business" :host "api.business.githubcopilot.com"))

(use-package gptel-integrations
  :straight nil
  :after gptel)

(use-package mcp
  :straight (:host github :repo "lizqwerscott/mcp.el" :files ("*.el"))
  :after gptel
  :general
  (my/leader-keys
    "l h" '(mcp-hub :which-key "mcp hub"))
  :config
  (require 'gptel-integrations)
  (setq gptel-use-tools t)
  (setq mcp-hub-servers
    `(("fastmail"
        :url "https://api.fastmail.com/mcp"
        :token (lambda ()
                 (auth-source-pick-first-password
                   :host "api.fastmail.com")))
       ("filesystem"
         :command "npx"
         :args ("-y" "@modelcontextprotocol/server-filesystem@latest"
		 ,(expand-file-name "~/workspace")))
       ("memory"
         :command "npx"
         :args ("-y" "@modelcontextprotocol/server-memory@latest")
         :env (:MEMORY_FILE_PATH ,(expand-file-name "mcp-memory.jsonl" user-emacs-directory)))
       ("fetch"
         :command "uvx"
         :args ("mcp-server-fetch@latest"))
       ("git"
         :command "uvx"
         :args ("mcp-server-git@latest"))
       ("time"
         :command "uvx"
         :args ("mcp-server-time@latest"))))
  (gptel-mcp-connect nil t))

(use-package git-gutter
  :straight t
  :config
  (global-git-gutter-mode +1)
  (set-face-background 'git-gutter:added nil)
  (set-face-background 'git-gutter:deleted nil)
  (set-face-background 'git-gutter:modified nil)

  (custom-set-variables
    '(git-gutter:window-width 1)
    '(git-gutter:modified-sign "~")
    '(git-gutter:added-sign "+")
    '(git-gutter:deleted-sign "-"))
  )

(use-package verb
  :straight t
  :defer t
  :custom
  (verb-babel-timeout 60))


(use-package vc
  :ensure nil
  :custom
  (vc-follow-symlinks t))

(use-package winner
  :ensure nil
  :bind (("C-c h" . winner-undo)
	  ("C-c l" . winner-redo))
  :defer t
  :config
  (winner-mode 1))

(use-package tab-bar
  :ensure nil
  :demand t
  :requires general
  :custom
  (tab-bar-show 1)
  (tab-bar-close-button-show nil)
  (tab-bar-new-button-show nil)
  :general
  (my/leader-keys
    "TAB"     '(:ignore t :which-key "tabs")
    "TAB TAB" '(tab-bar-switch-to-tab :which-key "switch tab")
    "TAB d"   '(tab-bar-close-tab :which-key "close tab")
    "TAB k"   '(tab-bar-close-tab-by-name :which-key "close tab by name")
    "TAB u"   '(tab-bar-undo-close-tab :which-key "undo close tab"))
  :config
  (tab-bar-mode 1))

(use-package request)
(use-package emojify)

(use-package org-social
  :requires general
  :general
  (my/leader-keys
    "n s"   '(:ignore t :which-key "social")
    "n s t" '(org-social-timeline :which-key "timeline")
    "n s n" '(org-social-new-post :which-key "new post")
    "n s r" '(org-social-new-reply :which-key "new reply"))
  :config
  (setq org-social-file (expand-file-name "refs/social.org" org-directory))
  (setq org-social-relay "https://relay.org-social.org/")
  (setq org-social-my-public-url "https://seds.nl/social.org"))
