return {
	{
		"RRethy/base16-nvim",
		priority = 1000,
		config = function()
			require('base16-colorscheme').setup({
				base00 = '#131313',
				base01 = '#131313',
				base02 = '#84807f',
				base03 = '#84807f',
				base04 = '#2b2929',
				base05 = '#eae4e3',
				base06 = '#eae4e3',
				base07 = '#eae4e3',
				base08 = '#c3433e',
				base09 = '#c3433e',
				base0A = '#bd4a30',
				base0B = '#42ab27',
				base0C = '#ca9083',
				base0D = '#bd4a30',
				base0E = '#ffd0c5',
				base0F = '#ffd0c5',
			})

			vim.api.nvim_set_hl(0, 'Visual', {
				bg = '#84807f',
				fg = '#eae4e3',
				bold = true
			})
			vim.api.nvim_set_hl(0, 'Statusline', {
				bg = '#bd4a30',
				fg = '#131313',
			})
			vim.api.nvim_set_hl(0, 'LineNr', { fg = '#84807f' })
			vim.api.nvim_set_hl(0, 'CursorLineNr', { fg = '#ca9083', bold = true })

			vim.api.nvim_set_hl(0, 'Statement', {
				fg = '#ffd0c5',
				bold = true
			})
			vim.api.nvim_set_hl(0, 'Keyword', { link = 'Statement' })
			vim.api.nvim_set_hl(0, 'Repeat', { link = 'Statement' })
			vim.api.nvim_set_hl(0, 'Conditional', { link = 'Statement' })

			vim.api.nvim_set_hl(0, 'Function', {
				fg = '#bd4a30',
				bold = true
			})
			vim.api.nvim_set_hl(0, 'Macro', {
				fg = '#bd4a30',
				italic = true
			})
			vim.api.nvim_set_hl(0, '@function.macro', { link = 'Macro' })

			vim.api.nvim_set_hl(0, 'Type', {
				fg = '#ca9083',
				bold = true,
				italic = true
			})
			vim.api.nvim_set_hl(0, 'Structure', { link = 'Type' })

			vim.api.nvim_set_hl(0, 'String', {
				fg = '#42ab27',
				italic = true
			})

			vim.api.nvim_set_hl(0, 'Operator', { fg = '#2b2929' })
			vim.api.nvim_set_hl(0, 'Delimiter', { fg = '#2b2929' })
			vim.api.nvim_set_hl(0, '@punctuation.bracket', { link = 'Delimiter' })
			vim.api.nvim_set_hl(0, '@punctuation.delimiter', { link = 'Delimiter' })

			vim.api.nvim_set_hl(0, 'Comment', {
				fg = '#84807f',
				italic = true
			})

			local current_file_path = vim.fn.stdpath("config") .. "/lua/plugins/dankcolors.lua"
			if not _G._matugen_theme_watcher then
				local uv = vim.uv or vim.loop
				_G._matugen_theme_watcher = uv.new_fs_event()
				_G._matugen_theme_watcher:start(current_file_path, {}, vim.schedule_wrap(function()
					local new_spec = dofile(current_file_path)
					if new_spec and new_spec[1] and new_spec[1].config then
						new_spec[1].config()
						print("Theme reload")
					end
				end))
			end
		end
	}
}
