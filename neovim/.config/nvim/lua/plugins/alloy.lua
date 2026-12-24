-- vim-alloy formats *.alloy on save by default; Conform owns formatting.
vim.g.alloy_fmt_on_save = 0

vim.filetype.add({
	extension = {
		alloy = "alloy",
	},
})

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("config.alloy", { clear = true }),
	pattern = "alloy",
	callback = function()
		vim.bo.commentstring = "// %s"
		vim.bo.comments = "://,s1:/*,mb:*,ex:*/"
	end,
})
