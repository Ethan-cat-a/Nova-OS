# Vaeltrio 2.2.0 · Everyday Essentials

Use the File menu or ⌘K to find each command. This build keeps migration optional.

## Bring your data over

- **Import Bookmarks** reads exported Safari and Chrome HTML files. It flattens folders and skips duplicate URLs, non-web links and links with embedded credentials.
- **Import Passwords** reads UTF-8 CSV files with URL, username and password columns. It supports common Safari, Chrome and 1Password headers. Review the counts and sample origins before saving. Only HTTPS logins with both fields are accepted. The first row wins within a file. Existing Keychain passwords are preserved.
- The file size limit is 8 MB. Only select trusted exports. Password CSV files are plaintext. Remove them once you have confirmed the import. Vaeltrio does not remove or modify the source file.

## Use a login

On a secure page, choose **Save Login** to enter credentials manually. Choose **Fill Login** and select an account to fill a visible username and empty password in a main-frame, same-origin POST form. Vaeltrio does not click Submit. A site can read values as soon as they are filled. Review the origin shown in the native prompt. Two-step sign-ins, embedded forms and some JavaScript sign-ins require manual entry.

Choose **Remove Login** on the same origin to remove one account. To replace a password, first ensure you have a copy of the new one, then remove the old login and save the new one.

Vaeltrio requests local authentication for each password action. The Mac password is an alternative to Touch ID. The file-based login Keychain handles item access separately. Authentication is enforced by the browser UI, not a biometric restriction on each Keychain item. Ad-hoc builds can prompt for Keychain access after an upgrade.

## Performance and privacy

Open Performance to choose 5, 10, 20, 30 or 60 minutes for automatic tab sleep. The default duration remains 20 minutes. The shield shows the number of configured domain rules across enabled filters. This measures coverage, not blocked requests.

## Development checks

Run `Tests/Essentials/run.sh` for synthetic parser and WebKit cases. Pass `--keychain` to create and remove a synthetic item under a unique test service. Run `Tests/Protection/run.sh` to check rule compilation and exceptions.

For manual regression testing, check authentication cancellation, account selection, switching Split View panes during authentication, and Keychain access across signed upgrades with a disposable account.
