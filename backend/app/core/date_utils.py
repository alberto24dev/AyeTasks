"""
Date utilities for ISO week handling and scoped date resolution.

Uses ISO 8601 week numbering where:
- Weeks start on Monday
- Week 1 is the week containing the first Thursday of the year
"""

from datetime import date, datetime, timedelta, timezone
from enum import Enum
from typing import Tuple


class DateScope(str, Enum):
    """Scoped date period types."""
    DAY = "DAY"
    WEEK = "WEEK"
    MONTH = "MONTH"


def get_current_utc() -> datetime:
    """Get current UTC datetime."""
    return datetime.now(timezone.utc)


def get_iso_week_number(dt: date | datetime) -> Tuple[int, int]:
    """
    Get the ISO year and week number for a given date.
    
    Args:
        dt: Date or datetime to get week number for.
        
    Returns:
        Tuple of (iso_year, iso_week_number).
    """
    if isinstance(dt, datetime):
        dt = dt.date()
    iso_cal = dt.isocalendar()
    return iso_cal.year, iso_cal.week


def get_iso_week_range(year: int, week: int) -> Tuple[datetime, datetime]:
    """
    Get the start and end datetime of an ISO week.
    
    Args:
        year: ISO year.
        week: ISO week number (1-53).
        
    Returns:
        Tuple of (week_start, week_end) as UTC datetimes.
        week_start is Monday 00:00:00, week_end is Sunday 23:59:59.
    """
    # Find January 4th of the year (always in week 1)
    jan_4 = date(year, 1, 4)
    
    # Find the Monday of week 1
    week_1_monday = jan_4 - timedelta(days=jan_4.weekday())
    
    # Calculate the Monday of the target week
    target_monday = week_1_monday + timedelta(weeks=week - 1)
    
    # Week starts Monday 00:00:00 UTC
    week_start = datetime(
        target_monday.year,
        target_monday.month,
        target_monday.day,
        0, 0, 0,
        tzinfo=timezone.utc,
    )
    
    # Week ends Sunday 23:59:59 UTC
    week_end = week_start + timedelta(days=6, hours=23, minutes=59, seconds=59)
    
    return week_start, week_end


def get_day_range(dt: date | datetime) -> Tuple[datetime, datetime]:
    """
    Get the start and end datetime of a day.
    
    Args:
        dt: Date or datetime to get day range for.
        
    Returns:
        Tuple of (day_start, day_end) as UTC datetimes.
    """
    if isinstance(dt, datetime):
        dt = dt.date()
    
    day_start = datetime(dt.year, dt.month, dt.day, 0, 0, 0, tzinfo=timezone.utc)
    day_end = datetime(dt.year, dt.month, dt.day, 23, 59, 59, tzinfo=timezone.utc)
    
    return day_start, day_end


def get_month_range(year: int, month: int) -> Tuple[datetime, datetime]:
    """
    Get the start and end datetime of a month.
    
    Args:
        year: Year.
        month: Month (1-12).
        
    Returns:
        Tuple of (month_start, month_end) as UTC datetimes.
    """
    month_start = datetime(year, month, 1, 0, 0, 0, tzinfo=timezone.utc)
    
    # Find the last day of the month
    if month == 12:
        next_month = datetime(year + 1, 1, 1, tzinfo=timezone.utc)
    else:
        next_month = datetime(year, month + 1, 1, tzinfo=timezone.utc)
    
    month_end = next_month - timedelta(seconds=1)
    
    return month_start, month_end


def resolve_scoped_date(
    scope: DateScope,
    reference_date: datetime | None = None,
) -> Tuple[datetime, datetime]:
    """
    Resolve a scoped date to a concrete date range.
    
    Args:
        scope: The scope type (DAY, WEEK, MONTH).
        reference_date: Reference date to resolve from (defaults to now).
        
    Returns:
        Tuple of (range_start, range_end) as UTC datetimes.
    """
    if reference_date is None:
        reference_date = get_current_utc()
    
    if scope == DateScope.DAY:
        return get_day_range(reference_date)
    
    elif scope == DateScope.WEEK:
        iso_year, iso_week = get_iso_week_number(reference_date)
        return get_iso_week_range(iso_year, iso_week)
    
    elif scope == DateScope.MONTH:
        return get_month_range(reference_date.year, reference_date.month)
    
    else:
        raise ValueError(f"Unknown scope: {scope}")


def is_within_scope(
    dt: datetime,
    scope: DateScope,
    reference_date: datetime | None = None,
) -> bool:
    """
    Check if a datetime falls within a scoped period.
    
    Args:
        dt: Datetime to check.
        scope: The scope type (DAY, WEEK, MONTH).
        reference_date: Reference date for the scope (defaults to now).
        
    Returns:
        True if dt is within the scope period.
    """
    range_start, range_end = resolve_scoped_date(scope, reference_date)
    return range_start <= dt <= range_end
