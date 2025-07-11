# Deadman

A command-line utility to monitor user logins and trigger actions or notifications if a user has not logged in for a specified number of days.

## Features

- Check the last login date for a specified user
- Trigger a custom command if the user has been inactive for a threshold period
- Send warnings if the user is approaching the inactivity threshold
- Pushover integration for notifications
- Dry run mode for testing

## Usage

```
Usage: deadman --user <username> --command <command> [options]

Options:
  -u, --user <username>           The user to check last login for
  -c, --command <command>         Command to trigger if threshold is reached
  -d, --dry-run                   Enable dry run mode (no command will be executed)
  -t, --trigger-threshold <days>  Number of days of inactivity before triggering the action (default: 7)
  -w, --warning-threshold <days>  Number of days of inactivity before sending a warning (default: 1)
      --pushover-token <token>    Pushover API token (required for notifications)
      --pushover-user <user>      Pushover user key (required for notifications)
  -h, --help                      Show help information
```

## Example

Trigger a script if user `alice` has not logged in for 7 days, and send a warning after 1 day:

```
deadman --user alice --command "ls ~" --trigger-threshold 7 --warning-threshold 1 --pushover-token $PUSHOVER_TOKEN --pushover-user $PUSHOVER_USER
```

## Scheduling

To run Deadman automatically every day, add a cron job:

```
0 2 * * * /usr/local/bin/deadman --user alice --command "ls ~" --trigger-threshold 7 --warning-threshold 1 --pushover-token $PUSHOVER_TOKEN --pushover-user $PUSHOVER_USER >> /var/log/deadman.log 2>&1
```

## License

MIT
