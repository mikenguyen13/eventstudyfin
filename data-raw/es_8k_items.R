# Form 8-K items and two codings of each. Run from the package root:
#   Rscript data-raw/es_8k_items.R
#
# Items and titles: SEC Form 8-K, General Instructions and items, form SEC 873
# (02-25), https://www.sec.gov/files/form8-k.pdf (read 2026-12-07). Titles
# are the form's, with straight apostrophes and a hyphen in Item 1.04.
#
# `driver`: the rule of Bochkay, Chychyla, Joffre and Krupa (2026, Management
# Science, doi:10.1287/mnsc.2024.06088). Items 2.02, 7.01 and 8.01 are
# disclosure-driven, Item 9.01 only carries exhibits, and every other item is
# event-driven. Items added after their sample (1.05 in 2023) follow the same
# rule.
#
# `initiator`: who sets off the underlying event. A judgment call made for
# this package and the books that cite it, not part of Bochkay et al. Codes
# for the common items match the table in the data_analysis book
# (33-event-study.Rmd, chunk es-8k-items).

sections <- c(
  "1" = "Registrant's Business and Operations",
  "2" = "Financial Information",
  "3" = "Securities and Trading Markets",
  "4" = "Matters Related to Accountants and Financial Statements",
  "5" = "Corporate Governance and Management",
  "6" = "Asset-Backed Securities",
  "7" = "Regulation FD",
  "8" = "Other Events",
  "9" = "Financial Statements and Exhibits"
)

# nolint start: line_length_linter.
es_8k_items <- tibble::tribble(
  ~item, ~title, ~initiator,
  "1.01", "Entry into a Material Definitive Agreement", "Firm",
  "1.02", "Termination of a Material Definitive Agreement", "Either",
  "1.03", "Bankruptcy or Receivership", "Either",
  "1.04", "Mine Safety - Reporting of Shutdowns and Patterns of Violations", "Outside party",
  "1.05", "Material Cybersecurity Incidents", "Outside party",
  "2.01", "Completion of Acquisition or Disposition of Assets", "Firm",
  "2.02", "Results of Operations and Financial Condition", "Varies",
  "2.03", "Creation of a Direct Financial Obligation or an Obligation under an Off-Balance Sheet Arrangement of a Registrant", "Firm",
  "2.04", "Triggering Events That Accelerate or Increase a Direct Financial Obligation or an Obligation under an Off-Balance Sheet Arrangement", "Outside party",
  "2.05", "Costs Associated with Exit or Disposal Activities", "Firm",
  "2.06", "Material Impairments", "Either",
  "3.01", "Notice of Delisting or Failure to Satisfy a Continued Listing Rule or Standard; Transfer of Listing", "Either",
  "3.02", "Unregistered Sales of Equity Securities", "Firm",
  "3.03", "Material Modification to Rights of Security Holders", "Firm",
  "4.01", "Changes in Registrant's Certifying Accountant", "Either",
  "4.02", "Non-Reliance on Previously Issued Financial Statements or a Related Audit Report or Completed Interim Review", "Either",
  "5.01", "Changes in Control of Registrant", "Either",
  "5.02", "Departure of Directors or Certain Officers; Election of Directors; Appointment of Certain Officers; Compensatory Arrangements of Certain Officers", "Either",
  "5.03", "Amendments to Articles of Incorporation or Bylaws; Change in Fiscal Year", "Firm",
  "5.04", "Temporary Suspension of Trading Under Registrant's Employee Benefit Plans", "Firm",
  "5.05", "Amendments to the Registrant's Code of Ethics, or Waiver of a Provision of the Code of Ethics", "Firm",
  "5.06", "Change in Shell Company Status", "Firm",
  "5.07", "Submission of Matters to a Vote of Security Holders", "Either",
  "5.08", "Shareholder Director Nominations", "Firm",
  "6.01", "ABS Informational and Computational Material", "Firm",
  "6.02", "Change of Servicer or Trustee", "Either",
  "6.03", "Change in Credit Enhancement or Other External Support", "Either",
  "6.04", "Failure to Make a Required Distribution", "Either",
  "6.05", "Securities Act Updating Disclosure", "Firm",
  "6.06", "Static Pool", "Firm",
  "7.01", "Regulation FD Disclosure", "Varies",
  "8.01", "Other Events", "Varies",
  "9.01", "Financial Statements and Exhibits", "Not applicable"
)
# nolint end

es_8k_items$section <- unname(sections[substr(es_8k_items$item, 1, 1)])
es_8k_items$driver <- ifelse(es_8k_items$item %in% c("2.02", "7.01", "8.01"), "Disclosure-driven",
  ifelse(es_8k_items$item == "9.01", "Exhibit", "Event-driven")
)
es_8k_items <- es_8k_items[c("item", "section", "title", "driver", "initiator")]

stopifnot(
  !anyDuplicated(es_8k_items$item),
  all(es_8k_items$initiator %in% c("Firm", "Either", "Outside party", "Varies", "Not applicable")),
  all(!grepl("[^ -~]", unlist(es_8k_items)))
)

usethis::use_data(es_8k_items, overwrite = TRUE, compress = "xz")
