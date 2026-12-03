;;; config.el -*- lexical-binding: t; -*-

;; light, dark, or sundial which follows the sun-theme timer through the day
(defconst theme-switcher-file (expand-file-name "~/.config/sun-theme/mode"))
(defconst theme-switcher-modes '("light" "dark" "sundial"))

;; tron is not a doom theme, so hand it a doom palette for the terminal export
(defconst theme-switcher-tron-palette
  '((bg . "#000000") (bg-alt . "#0E1926") (fg . "#B0CCDC") (fg-alt . "#90ACBC")
    (base0 . "#000000") (base1 . "#0E1926") (base2 . "#1B324B") (base3 . "#2B4255")
    (base4 . "#3D5666") (base5 . "#5A7387") (base6 . "#6A8397") (base7 . "#90ACBC")
    (base8 . "#CBECFF") (grey . "#5A7387")
    (red . "#B62D66") (orange . "#DEB45B") (green . "#4BB5BE") (teal . "#BBF0EF")
    (yellow . "#DEB45B") (blue . "#387AAA") (dark-blue . "#040E3F") (magenta . "#FF7DBB")
    (violet . "#B62D66") (cyan . "#8Fd4FF") (dark-cyan . "#4BB5BE")))

(defun theme-switcher-current ()
  (or (ignore-errors
        (with-temp-buffer
          (insert-file-contents theme-switcher-file)
          (car (member (string-trim (buffer-string)) theme-switcher-modes))))
      "sundial"))

(defun theme-switcher (mode)
  "Switch colour MODE and apply it now."
  (interactive (list (completing-read "Theme mode: " theme-switcher-modes nil t)))
  (make-directory (file-name-directory theme-switcher-file) t)
  (with-temp-file theme-switcher-file (insert mode "\n"))
  (pcase mode
    ("dark"
     (setq doom-theme 'tron-legacy
           doom-themes--colors theme-switcher-tron-palette)
     (load-theme 'tron-legacy t))
    ("light"
     (setq doom-theme 'sunset-light
           sunset-light-darkness 0.0)
     (load-theme 'sunset-light t))
    ("sundial"
     (setq doom-theme 'sunset-light
           sunset-light-darkness nil)
     (start-process "sun-theme" nil (expand-file-name "~/.local/bin/sun-theme"))))
  (message "theme mode: %s" mode))

;; doom's load-theme moves to SPC h t l
(define-key help-map "t" nil)
(map! :map help-map
      (:prefix ("t" . "theme")
       :desc "Theme mode" "t" #'theme-switcher
       :desc "Load theme" "l" #'load-theme))

(pcase (theme-switcher-current)
  ("dark" (setq doom-theme 'tron-legacy doom-themes--colors theme-switcher-tron-palette))
  ("light" (setq doom-theme 'sunset-light sunset-light-darkness 0.0))
  (_ (setq doom-theme 'sunset-light)))

(setq tron-legacy-theme-vivid-cursor t
      doom-themes-padded-modeline t)

(load! "fonts")

(when (eq system-type (quote darwin))
  (setq frame-resize-pixelwise t
        mac-command-modifier (quote meta)
        mac-option-modifier (quote super)
        ns-command-modifier (quote meta)
        ns-option-modifier (quote super)))

;; keep kitty's colours in lockstep with whatever theme Emacs is using
(load! "kitty-theme")

(load! "letters-banner")

;; major-mode leader on "," like Spacemacs
(setq doom-localleader-key ","
      doom-localleader-alt-key "M-,")

(setq scroll-conservatively 101
      scroll-margin 3)

(use-package! visible-auto-revert
  :demand t
  :config
  (remove-hook 'doom-first-file-hook #'doom-auto-revert-mode)
  (doom-auto-revert-mode -1)
  (global-auto-revert-mode -1)
  (setq auto-revert-use-notify t)
  (visible-auto-revert-mode 1))

(after! corfu
  (setq corfu-auto-delay 0.2))

;; snap-packaged Firefox cannot read /tmp, so browser previews must live in $HOME
(setq browse-url-temp-dir (expand-file-name "~/tmp"))
;; explicit CDN URL: Ubuntu's pandoc defaults --katex to a local path that
;; snap-packaged Firefox cannot read anyway
(setq markdown-command "pandoc -f gfm -t html5 --katex=https://cdn.jsdelivr.net/npm/katex@0.16/dist/ -s")

;; auto-register repos under ~/dev on startup
(setq projectile-project-search-path '("~/dev"))

(after! projectile
  (setq projectile-enable-caching t
        projectile-globally-ignored-file-suffixes '(".whl" ".log" ".txt")
        projectile-globally-ignored-files '("*[0-9][0-9][0-9][0-9][0-9]*")))

(after! forge
  (add-to-list 'forge-alist
               '("gitlab.werewolf-banded.ts.net"
                 "gitlab.werewolf-banded.ts.net/api/v4"
                 "gitlab.werewolf-banded.ts.net"
                 forge-gitlab-repository)))

;; Spacemacs-style pop-ups: a lone window splits beside itself, right on a
;; landscape frame and below on a portrait one, otherwise the other window is reused
(defun my-main-windows ()
  (seq-remove (lambda (window)
                (or (window-parameter window 'window-side)
                    (window-parameter window 'popup)))
              (window-list nil 'no-minibuf)))

(defun my-split-window-by-aspect (&optional window)
  (let ((window (or window (selected-window))))
    (when (and (= (length (my-main-windows)) 1)
               (not (window-parameter window 'window-side)))
      (split-window window nil
                    (if (>= (frame-pixel-width) (frame-pixel-height)) 'right 'below)))))

(setq split-window-preferred-function #'my-split-window-by-aspect)

(defvar my-display-beside-action
  '((display-buffer-reuse-window display-buffer-pop-up-window display-buffer-use-some-window)
    (inhibit-same-window . t)
    (some-window . mru))
  "Show a buffer next to the current one without ever adding a third window.")

;; RET / click in magit diffs always visit the editable worktree file,
;; never the read-only .~{index}~ / .~HEAD~ blob, in the other window so magit stays put
(defun my-magit-visit-file-reuse-window ()
  "Visit the worktree file at point in an existing window, never a new split."
  (interactive)
  (magit-diff-visit-file--internal
   t (lambda (buf) (pop-to-buffer buf my-display-beside-action))))

;; menus sit in a bottom side window so closing one never deletes a real window
(after! transient
  (setq transient-display-buffer-action
        '((display-buffer-in-side-window)
          (side . bottom)
          (dedicated . t)
          (inhibit-same-window . t))))

(after! magit
  ;; status pops into a side-by-side window instead of taking the current one
  (setq magit-display-buffer-function #'magit-display-buffer-traditional)
  (define-key magit-file-section-map (kbd "RET") #'my-magit-visit-file-reuse-window)
  (define-key magit-hunk-section-map (kbd "RET") #'my-magit-visit-file-reuse-window)
  (define-key magit-file-section-map [remap magit-visit-thing] #'my-magit-visit-file-reuse-window)
  (define-key magit-hunk-section-map [remap magit-visit-thing] #'my-magit-visit-file-reuse-window))

;; Spacemacs-style SPC TAB for the last buffer, workspaces move to SPC W
(when-let* ((workspace_map (lookup-key doom-leader-map (kbd "TAB")))
            ((keymapp workspace_map)))
  (map! :leader
        :desc "workspace" "W" workspace_map
        :desc "Last buffer" "TAB" #'evil-switch-to-windows-last-buffer))

;; Spacemacs-style window numbers (overrides Doom's SPC 1-9 workspace switching;
;; workspaces remain reachable via SPC W 1-9)
(use-package! winum
  :config
  (setq winum-auto-setup-mode-line nil)
  (winum-mode)
  (map! :leader
        :desc "Sidebar (dirvish)" "0" #'dirvish-side
        :desc "Window 1" "1" #'winum-select-window-1
        :desc "Window 2" "2" #'winum-select-window-2
        :desc "Window 3" "3" #'winum-select-window-3
        :desc "Window 4" "4" #'winum-select-window-4
        :desc "Window 5" "5" #'winum-select-window-5
        :desc "Window 6" "6" #'winum-select-window-6
        :desc "Window 7" "7" #'winum-select-window-7
        :desc "Window 8" "8" #'winum-select-window-8
        :desc "Window 9" "9" #'winum-select-window-9))

;; Spacemacs muscle memory: SPC g s = status, SPC a = applications
;; (embark-act stays on C-;)
(map! :leader
      :desc "M-x" "SPC" #'execute-extended-command
      :desc "Magit status" "g s" #'magit-status
      :desc "Truncate lines" "t t" #'toggle-truncate-lines
      (:prefix ("a" . "applications")
       :desc "Dired" "d" #'dired))

;; smerge-mode toggle and navigation
(defvar smerge-original-bindings nil
  "Store original keybindings to restore when exiting smerge-mode.")

(defun smerge-mode-toggle ()
  "Toggle smerge-mode and set up local keybindings."
  (interactive)
  (require 'smerge-mode)
  (if (bound-and-true-p smerge-mode)
      (progn
        (when smerge-original-bindings
          (dolist (binding smerge-original-bindings)
            (evil-local-set-key 'normal (kbd (car binding)) (cdr binding)))
          (setq smerge-original-bindings nil))
        (smerge-mode -1)
        (message "smerge-mode disabled"))
    (progn
      (setq smerge-original-bindings
            (list (cons "j" (lookup-key evil-normal-state-local-map (kbd "j")))
                  (cons "k" (lookup-key evil-normal-state-local-map (kbd "k")))
                  (cons "l" (lookup-key evil-normal-state-local-map (kbd "l")))
                  (cons "u" (lookup-key evil-normal-state-local-map (kbd "u")))))
      (smerge-mode 1)
      (message "smerge-mode enabled - use SPC g m to exit")
      (evil-local-set-key 'normal (kbd "j") 'smerge-next)
      (evil-local-set-key 'normal (kbd "k") 'smerge-prev)
      (evil-local-set-key 'normal (kbd "l") 'smerge-keep-lower)
      (evil-local-set-key 'normal (kbd "u") 'smerge-keep-upper))))

(map! :leader :desc "Toggle smerge" "g m" #'smerge-mode-toggle)

(defun my-project-root (file)
  "Find the project root from FILE by locating .git and .pre-commit-config.yaml."
  (when-let ((git-root (locate-dominating-file file ".git")))
    (when (file-exists-p (expand-file-name ".pre-commit-config.yaml" git-root))
      git-root)))

;; --- uv workspace venv auto-activation ---
;; uv puts a single .venv at the workspace root; nested workspace members
;; import each other via editable .pth files in that venv. Activating the
;; nearest .venv before LSP starts lets pyright resolve cross-package imports.
(defun my-uv-venv-find (file)
  "Walk up from FILE to find a .venv directory; return its absolute path or nil."
  (when file
    (when-let ((dir (locate-dominating-file file ".venv")))
      (let ((venv (expand-file-name ".venv" dir)))
        (and (file-directory-p venv) venv)))))

(defun my-uv-venv-activate ()
  "Activate the nearest uv-managed .venv for the current python buffer."
  (when (and buffer-file-name (derived-mode-p 'python-mode 'python-ts-mode))
    (when-let ((venv (my-uv-venv-find buffer-file-name)))
      (unless (and (boundp 'pyvenv-virtual-env)
                   pyvenv-virtual-env
                   (string= (file-name-as-directory venv)
                            (file-name-as-directory pyvenv-virtual-env)))
        (pyvenv-activate venv)
        (message "uv venv activated: %s" venv)))))

;; depth -90 so this runs before lsp setup on the mode hooks
(add-hook 'python-mode-hook #'my-uv-venv-activate -90)
(add-hook 'python-ts-mode-hook #'my-uv-venv-activate -90)

;; Belt-and-braces: tell lsp-pyright explicitly where the venv lives,
;; in case it's consulted before VIRTUAL_ENV is read.
(after! lsp-pyright
  (defun my-lsp-pyright-set-venv ()
    (when-let ((venv (and buffer-file-name
                          (my-uv-venv-find buffer-file-name))))
      (setq-local lsp-pyright-venv-path (file-name-directory
                                         (directory-file-name venv)))))
  (add-hook 'python-mode-hook #'my-lsp-pyright-set-venv -89)
  (add-hook 'python-ts-mode-hook #'my-lsp-pyright-set-venv -89))

;; Stop lsp-mode's file watcher from drowning in giant build/venv trees.
;; Without this, opening any file under arc hangs while lsp tries to register
;; file watches for ~12 G of .venv + 5 G of .uv_cache.
(after! lsp-mode
  (dolist (pat '("[/\\\\]\\.venv\\'"
                 "[/\\\\]\\.uv_cache\\'"
                 "[/\\\\]target\\'"
                 "[/\\\\]node_modules\\'"
                 "[/\\\\]dist\\'"
                 "[/\\\\]build\\'"
                 "[/\\\\]log\\'"
                 "[/\\\\]ros_ws[/\\\\]\\(build\\|install\\|log\\)\\'"
                 "[/\\\\]protogen[/\\\\]\\(ts\\|rust\\|go\\)\\'"))
    (add-to-list 'lsp-file-watch-ignored-directories pat))
  (setq lsp-file-watch-threshold 50000
        lsp-enable-file-watchers t))

;; --- C/C++ via clangd running inside the podman dev container ---
;; ROS headers live only at /opt/ros/jazzy/include in the container, and
;; the workspace is bind-mounted as host /home/hasan/dev/arc -> container /arc.
;; The wrapper at ~/.local/bin/clangd-arc-podman does `podman exec` + LSP
;; path translation so jump-to-def / xref work transparently.
(defvar my-arc-root (expand-file-name "~/dev/arc/"))
(defvar my-arc-hash
  (substring (secure-hash 'sha256 (directory-file-name my-arc-root)) 0 8))

(defun my-arc-cpp-container-for (file)
  "Compute the podman dev container name for FILE under arc, or nil."
  (when (and (eq system-type 'gnu/linux)
             file (string-prefix-p my-arc-root (expand-file-name file)))
    (when-let* ((dir (locate-dominating-file file "pyproject.toml"))
                (pyproject (expand-file-name "pyproject.toml" dir))
                (name (with-temp-buffer
                        (insert-file-contents pyproject)
                        (goto-char (point-min))
                        (when (re-search-forward
                               "^name\\s-*=\\s-*\"\\([^\"]+\\)\"" nil t)
                          (match-string 1)))))
      (unless (string= name "arc")
        (concat name "-dev-" my-arc-hash)))))

(defun my-arc-cpp-setup ()
  "If this C/C++ buffer is under arc, point clangd at the in-container wrapper."
  (when-let ((container (and buffer-file-name
                             (my-arc-cpp-container-for buffer-file-name))))
    (setq-local lsp-clients-clangd-executable
                (expand-file-name "~/.local/bin/clangd-arc-podman"))
    (setq-local lsp-clients-clangd-args
                (list (concat "--arc-container=" container)
                      "--compile-commands-dir=/radical/devel/build"
                      "--background-index"
                      "--header-insertion=never"
                      "--clang-tidy"))))

(dolist (h '(c-mode-hook c++-mode-hook c-ts-mode-hook c++-ts-mode-hook))
  (add-hook h #'my-arc-cpp-setup -90))

;; clang-format on save for C/C++ only (was c-c++-enable-clang-format-on-save)
(add-hook! '(c-mode-hook c++-mode-hook c-ts-mode-hook c++-ts-mode-hook)
           #'apheleia-mode)

;; ROS splits src/ and include/<pkg>/
(after! find-file
  (setq cc-search-directories
        '("." "../src" "../include/*" "../../src" "/usr/include" "/usr/local/include/*")))

(defmacro my-map-other-file! (keymap)
  `(map! :map ,keymap
         (:localleader :desc "Other file" "ga" #'ff-find-other-file)
         (:leader :desc "Other file" "mga" #'ff-find-other-file)))

(after! cc-mode (my-map-other-file! c-mode-base-map))
(after! c-ts-mode (my-map-other-file! c-ts-base-mode-map))

(defun my-run-pre-commit-after-magit-stage ()
  "Run pre-commit on the staged file if in a valid Python project."
  (when (and (eq major-mode 'python-mode) buffer-file-name)
    (when (my-project-root buffer-file-name)
      (let* ((output-buffer-name "*pre-commit*")
             (command (format "pre-commit run --files %s"
                              (shell-quote-argument buffer-file-name))))
        (display-buffer (get-buffer-create output-buffer-name)
                        `((display-buffer-in-side-window)
                          (side . bottom)
                          (window-height . 10)
                          (preserve-size . (nil . t))
                          (window-parameters . ((no-other-window . t)))))
        (message "Running pre-commit after staging...")
        (async-shell-command command output-buffer-name)))))

(add-hook 'magit-post-stage-hook #'my-run-pre-commit-after-magit-stage)

;; dumb-jump configuration
(after! dumb-jump
  (setq dumb-jump-selector 'completing-read
        dumb-jump-force-searcher 'rg
        dumb-jump-prefer-searcher 'rg
        dumb-jump-debug nil
        dumb-jump-aggressive t
        dumb-jump-max-find-time 10
        dumb-jump-confirm-jump-to-modified-file nil)
  (add-to-list 'dumb-jump-language-file-exts
               '(:language "python" :ext "py" :agtype "python" :rgtype "py")))

(map! :leader
      (:prefix ("d" . "dumb-jump")
       :desc "Jump to definition" "j" #'dumb-jump-go
       :desc "Jump back" "B" #'dumb-jump-back
       :desc "Jump with prompt" "i" #'dumb-jump-go-prompt
       :desc "Jump other window" "o" #'dumb-jump-go-other-window))

;; claude-code-ide (was the claude-code layer)
(setq claude-code-ide-window-side 'right
      claude-code-ide-window-width 100)

(defvar my_minuet_cli_backend 'claude
  "Authenticated CLI used for inline completions.")

(defun my-minuet-use-claude ()
  "Use Claude Code for inline completions."
  (interactive)
  (setq my_minuet_cli_backend 'claude)
  (message "Inline completions will use Claude Code"))

(defun my-minuet-use-codex ()
  "Use Codex for inline completions."
  (interactive)
  (setq my_minuet_cli_backend 'codex)
  (message "Inline completions will use Codex"))

(defun my-minuet-cli-prompt (context)
  "Build an inline-completion prompt from Minuet CONTEXT."
  (format
   (concat
    "Act as an inline code completion engine. Predict only the text that "
    "belongs at <cursor>. Return exactly the text to insert, with no Markdown "
    "fence, explanation, or surrounding existing code. Do not use tools.\n\n"
    "%s\n<context-before>\n%s\n</context-before>\n"
    "<cursor></cursor>\n<context-after>\n%s\n</context-after>")
   (plist-get context :language-and-tab)
   (plist-get context :before-cursor)
   (plist-get context :after-cursor)))

(defun my-minuet-cli-project-root ()
  "Return the current local project root."
  (when (file-remote-p default-directory)
    (user-error "CLI completions are unavailable in remote buffers"))
  (if-let ((project (project-current nil)))
      (project-root project)
    default-directory))

(defun my-minuet-cli-command (project_root)
  "Build the CLI command for PROJECT_ROOT."
  (pcase my_minuet_cli_backend
    ('claude
     (list (executable-find "claude")
           "--print"
           "--no-session-persistence"
           "--tools" ""))
    ('codex
     (list (executable-find "codex")
           "exec"
           "--ephemeral"
           "--sandbox" "read-only"
           "--color" "never"
           "--skip-git-repo-check"
           "--cd" project_root))
    (_ (user-error "Unknown inline completion backend: %s"
                   my_minuet_cli_backend))))

(defun my-minuet-cli-clean-output (output)
  "Remove CLI framing from completion OUTPUT."
  (let ((text (replace-regexp-in-string "\\r?\\n\\'" "" output)))
    (if (string-match
         "\\````[^\n]*\n\\(\\(?:.\\|\n\\)*\\)\n```[[:space:]]*\\'"
         text)
        (match-string 1 text)
      text)))

(defun minuet--cli-available-p ()
  "Return non-nil when the selected authenticated CLI is installed."
  (executable-find (symbol-name my_minuet_cli_backend)))

(defun minuet--cli-complete (context callback)
  "Request a CLI completion for CONTEXT and pass it to CALLBACK."
  (let* ((target_buffer (current-buffer))
         (project_root (my-minuet-cli-project-root))
         (prompt (my-minuet-cli-prompt context))
         (command (my-minuet-cli-command project_root))
         (stdout_buffer (generate-new-buffer " *minuet-cli-output*"))
         (stderr_buffer (generate-new-buffer " *minuet-cli-errors*"))
         process)
    (message "Minuet: dispatching to %s..." my_minuet_cli_backend)
    (condition-case error_data
        (let ((default-directory project_root))
          (setq process
                (make-process
                 :name (format "minuet-%s" my_minuet_cli_backend)
                 :command command
                 :buffer stdout_buffer
                 :stderr stderr_buffer
                 :coding 'utf-8-unix
                 :connection-type 'pipe
                 :noquery t
                 :sentinel
                 (lambda (finished_process _event)
                   (when (memq (process-status finished_process) '(exit signal))
                     (set-process-sentinel finished_process nil)
                     (when (buffer-live-p target_buffer)
                       (with-current-buffer target_buffer
                         (setq minuet--current-requests
                               (delq finished_process minuet--current-requests))))
                     (unwind-protect
                         (cond
                          ((and (eq (process-status finished_process) 'exit)
                                (zerop (process-exit-status finished_process)))
                           (when (buffer-live-p target_buffer)
                             (let* ((output
                                     (with-current-buffer stdout_buffer
                                       (buffer-string)))
                                    (completion
                                     (my-minuet-cli-clean-output output)))
                               (funcall callback
                                        (unless (string-empty-p completion)
                                          (list completion))))))
                          ((eq (process-status finished_process) 'exit)
                           (let ((error_text
                                  (with-current-buffer stderr_buffer
                                    (string-trim (buffer-string)))))
                             (minuet--log
                              (format "%s CLI failed: %s"
                                      my_minuet_cli_backend
                                      (truncate-string-to-width error_text 500))
                              t)))
                          (t nil))
                       (when (buffer-live-p stdout_buffer)
                         (kill-buffer stdout_buffer))
                       (when (buffer-live-p stderr_buffer)
                         (kill-buffer stderr_buffer)))))))
          (push process minuet--current-requests)
          (process-send-string process prompt)
          (process-send-eof process))
      (error
       (when (buffer-live-p stdout_buffer)
         (kill-buffer stdout_buffer))
       (when (buffer-live-p stderr_buffer)
         (kill-buffer stderr_buffer))
       (signal (car error_data) (cdr error_data))))))

;; Minuet supplies the overlay UI; authenticated CLIs supply completions.
(use-package! minuet
  :bind (("M-i" . #'minuet-show-suggestion)
         :map minuet-active-mode-map
         ("TAB" . #'minuet-accept-suggestion)
         ("<tab>" . #'minuet-accept-suggestion)
         ("M-a" . #'minuet-accept-suggestion-line)
         ("M-w" . #'minuet-accept-suggestion-word)
         ("M-n" . #'minuet-next-suggestion)
         ("M-p" . #'minuet-previous-suggestion)
         ("C-g" . #'minuet-dismiss-suggestion))
  :config
  (setq minuet-provider 'cli
        minuet-n-completions 1))

;; gptel: in-buffer LLM chat/rewrite through the direct Anthropic API.
;; (machine api.anthropic.com login apikey password sk-...)
(use-package! gptel
  :defer t
  :init
  (map! :leader
        (:prefix ("l" . "llm")
         :desc "gptel chat" "l" #'gptel
         :desc "Send region/buffer" "s" #'gptel-send
         :desc "Rewrite region" "r" #'gptel-rewrite
         :desc "Add to context" "a" #'gptel-add
         :desc "Menu" "m" #'gptel-menu
         :desc "Inline completion" "i" #'minuet-show-suggestion
         :desc "Use Claude for inline" "c" #'my-minuet-use-claude
         :desc "Use Codex for inline" "x" #'my-minuet-use-codex))
  :config
  (setq gptel-default-mode 'org-mode
        gptel-model 'claude-opus-5
        gptel-backend (gptel-make-anthropic "Claude" :stream t :key gptel-api-key)))

;; agent-shell: ACP agents in Emacs, on subscription logins rather than API keys
(use-package! agent-shell
  :defer t
  :commands (agent-shell agent-shell-cursor-start-agent agent-shell-anthropic-start-claude-code)
  :init
  (map! :leader
        (:prefix ("l" . "llm")
         :desc "Cursor agent" "C" #'agent-shell-cursor-start-agent)
        (:prefix "a"
         :desc "Agent shell" "c" #'agent-shell))
  (set-evil-initial-state! 'agent-shell-mode 'emacs)
  :config
  (setq agent-shell-cursor-authentication
        (agent-shell-cursor-make-authentication :none t)
        agent-shell-display-action my-display-beside-action
        agent-shell-file-display-action my-display-beside-action)
  (map! :map agent-shell-mode-map
        "<escape>" #'evil-normal-state
        "<up>" #'my-agent-scroll-up
        "<down>" #'my-agent-scroll-down
        :n "q" #'quit-window
        :n "i" #'my-agent-chat
        :n "a" #'my-agent-chat
        :n "x" #'my-agent-stop
        :n "dd" #'my-agent-clear-input
        :n "<up>" #'my-agent-scroll-up
        :n "<down>" #'my-agent-scroll-down)
  (set-face-attribute 'agent-shell-input nil :inherit 'my-agent-user)
  (add-hook 'agent-shell-mode-hook #'my-agent-shell-setup))

;; agent buffers type into the prompt by default, Esc gives full vim for reading
(defun my-agent-scroll-down ()
  (interactive)
  (ignore-errors (scroll-up-line)))

(defun my-agent-scroll-up ()
  (interactive)
  (ignore-errors (scroll-down-line)))

(defun my-agent-stop ()
  "Interrupt the agent without confirming."
  (interactive)
  (agent-shell-interrupt t))

(defun my-agent-clear-input ()
  "Discard the unsent prompt."
  (interactive)
  (when-let* ((process (get-buffer-process (current-buffer))))
    (delete-region (or (marker-position comint-accum-marker) (process-mark process))
                   (point-max))))

(defun my-agent-chat ()
  "Return to typing in the prompt."
  (interactive)
  (evil-emacs-state)
  (goto-char (point-max)))

(defun my-agent-refocus (window)
  (when (eq window (selected-window))
    (with-selected-window window
      (my-agent-chat))))

(defun my-agent-shell-setup ()
  (setq-local comint-scroll-to-bottom-on-input 'this
              evil-emacs-state-cursor 'bar)
  (add-hook 'window-selection-change-functions #'my-agent-refocus nil t)
  (add-hook 'after-change-functions #'my-agent-schedule-tint nil t))

;; translucent bubbles, agent in the theme's orange and you in its accent
(defface my-agent-reply '((t :extend t)) "Background behind agent replies.")
(defface my-agent-user '((t :extend t)) "Background behind your prompts.")

(defun my-agent-theme-h ()
  (let ((bg (doom-color 'bg)))
    (set-face-attribute 'my-agent-reply nil
                        :background (doom-blend (hasan/kt--color 'peach 'orange) bg 0.15))
    (set-face-attribute 'my-agent-user nil
                        :background (doom-blend (hasan/kt--color 'sky 'cyan) bg 0.15))))

(add-hook 'doom-load-theme-hook #'my-agent-theme-h)

(defun my-agent-reply-p (_ state)
  (string-suffix-p "agent_message_chunk" (or (map-elt state :qualified-id) "")))

(defun my-agent-tint-replies ()
  (remove-overlays (point-min) (point-max) 'my-agent-tint t)
  (save-excursion
    (goto-char (point-min))
    (let (match)
      (while (setq match (text-property-search-forward 'agent-shell-ui-state nil #'my-agent-reply-p))
        (let ((overlay (make-overlay (prop-match-beginning match) (prop-match-end match))))
          (overlay-put overlay 'my-agent-tint t)
          (overlay-put overlay 'face 'my-agent-reply)
          (overlay-put overlay 'priority -50))))))

(defvar-local my-agent-tint-timer nil)

(defun my-agent-schedule-tint (&rest _)
  (unless (timerp my-agent-tint-timer)
    (setq my-agent-tint-timer
          (run-with-timer 0.2 nil
                          (lambda (buffer)
                            (when (buffer-live-p buffer)
                              (with-current-buffer buffer
                                (setq my-agent-tint-timer nil)
                                (my-agent-tint-replies))))
                          (current-buffer)))))

;; difftastic: structural diffs from magit (needs the difft binary)
(use-package! difftastic
  :defer t
  :init
  (after! magit-diff
    (transient-append-suffix 'magit-diff '(-1 -1)
      [("D" "Difftastic diff (dwim)" difftastic-magit-diff)
       ("S" "Difftastic show" difftastic-magit-show)])))

;; clipboard integration in terminal mode (Wayland)
(unless (display-graphic-p)
  (when (executable-find "wl-copy")
    (setq interprogram-cut-function
          (lambda (text)
            (with-temp-buffer
              (insert text)
              (call-process-region (point-min) (point-max) "wl-copy" nil nil nil))))
    (setq interprogram-paste-function
          (lambda ()
            (with-temp-buffer
              (call-process "wl-paste" nil t nil "--no-newline")
              (when (> (buffer-size) 0)
                (buffer-string)))))))

;; SSH find-file shortcut
(defun find-file-ssh ()
  (interactive)
  (minibuffer-with-setup-hook
      (lambda () (insert "/ssh:"))
    (call-interactively 'find-file)))
(global-set-key (kbd "C-x C-g") 'find-file-ssh)

;; mpv video player integration
(use-package! mpv
  :defer t
  :init
  (map! :leader
        :desc "Play video (mpv)" "a v" #'mpv-play-tramp-aware
        :desc "Kill mpv" "a V" #'mpv-kill)
  :config
  (defun mpv-play-tramp-aware (file)
    (interactive "fVideo file: ")
    (if (tramp-tramp-file-p file)
        (let* ((vec (tramp-dissect-file-name file))
               (user (tramp-file-name-user vec))
               (host (tramp-file-name-host vec))
               (path (tramp-file-name-localname vec))
               (sftp-url (format "sftp://%s%s%s"
                                 (if user (concat user "@") "")
                                 host
                                 path)))
          (start-process "mpv" nil "mpv" sftp-url))
      (mpv-play file)))
  (defun mpv-play-video-at-point ()
    (interactive)
    (let ((file (dired-get-file-for-visit)))
      (mpv-play-tramp-aware file))))

(after! dired
  (define-key dired-mode-map (kbd "v") 'mpv-play-video-at-point))
