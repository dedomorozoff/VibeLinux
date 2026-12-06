# VibeLinux USB — Neovim
# Минималистичный вход в dev-стек: без тяжёлого дистрибутива плагинов,
# но с вменяемыми дефолтами и подсказкой, как доставить полный набор.

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.signcolumn = "yes"
vim.opt.termguicolors = true

vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.smartindent = true
vim.opt.wrap = false

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.incsearch = true
vim.opt.hlsearch = true

vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.scrolloff = 8
vim.opt.updatetime = 250
vim.opt.splitright = true
vim.opt.splitbelow = true

vim.opt.undofile = true
vim.opt.swapfile = false
vim.opt.backup = false

-- Прозрачный фон под палитру терминала
vim.cmd("highlight Normal guibg=NONE ctermbg=NONE")
vim.cmd("highlight NonText guibg=NONE ctermbg=NONE")
vim.cmd("colorscheme habamax")

-- Лидер
vim.g.mapleader = " "
vim.keymap.set("n", "<leader>w", ":w<CR>", { desc = "сохранить" })
vim.keymap.set("n", "<leader>q", ":q<CR>", { desc = "выйти" })
vim.keymap.set("n", "<leader>e", ":Ex<CR>", { desc = "проводник" })
vim.keymap.set("n", "<leader>h", ":nohlsearch<CR>", { desc = "снять подсветку" })

vim.keymap.set("n", "<C-h>", "<C-w>h")
vim.keymap.set("n", "<C-j>", "<C-w>j")
vim.keymap.set("n", "<C-k>", "<C-w>k")
vim.keymap.set("n", "<C-l>", "<C-w>l")

-- Сообщение при первом запуске, если нет сборки LazyVim
if vim.fn.isdirectory(vim.fn.stdpath("data") .. "/lazy/lazy.nvim") == 0 then
  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = function()
      vim.notify(
        "VibeLinux USB: базовый Neovim.\n"
          .. "Полный LSP-набор: git clone https://github.com/LazyVim/starter ~/.config/nvim",
        vim.log.levels.INFO
      )
    end,
  })
end
