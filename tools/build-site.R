# pkgdown renders every root-level Markdown file, including AGENTS.md.
# Keep repository instructions out of the published package website.
pkgdown::build_site_github_pages(new_process = FALSE, install = TRUE)

site_dir <- "docs"
unlink(file.path(site_dir, c("AGENTS.html", "AGENTS.md")))

search_path <- file.path(site_dir, "search.json")
search <- jsonlite::read_json(search_path, simplifyVector = FALSE)
search <- Filter(function(entry) {
  !is.character(entry$path) || !grepl("/AGENTS\\.html$", entry$path)
}, search)
jsonlite::write_json(search, search_path, auto_unbox = TRUE)

sitemap_path <- file.path(site_dir, "sitemap.xml")
sitemap <- readLines(sitemap_path, warn = FALSE)
writeLines(sitemap[!grepl("/AGENTS\\.html", sitemap)], sitemap_path)
