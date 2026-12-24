vim.filetype.add({
	pattern = {
		[".*/%.github/workflows/.*%.ya?ml"] = "yaml.ghaction",
	},
})

local lint = require("lint")

-- alloy validate reads a file path, writes diagnostics to stderr, and exits non-zero on failure.
lint.linters.alloy_validate = {
	cmd = "alloy",
	args = { "validate" },
	stdin = false,
	stream = "stderr",
	ignore_exitcode = true,
	-- Lua patterns have no alternation, so severity is captured as a word.
	parser = require("lint.parser").from_pattern(
		[[^(%a+): (.-):(%d+):(%d+): (.*)$]],
		{ "severity", "file", "lnum", "col", "message" },
		{
			Error = vim.diagnostic.severity.ERROR,
			Warning = vim.diagnostic.severity.WARN,
		},
		{ source = "alloy_validate" }
	),
}

lint.linters_by_ft = {
	dockerfile = { "hadolint" },
	sh = { "shellcheck" },
	bash = { "shellcheck" },
	go = { "golangcilint" },
	["yaml.ghaction"] = { "actionlint" },
	terraform = { "tflint" },
	tf = { "tflint" },
	["terraform-vars"] = { "tflint" },
	alloy = { "alloy_validate" },
}

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "BufReadPost", "InsertLeave" }, {
	group = vim.api.nvim_create_augroup("config.lint", { clear = true }),
	callback = function()
		require("lint").try_lint()
	end,
})
