"""Measure a completed 5-minute Memos window. Pass the end UTC timestamp as ISO 8601."""
import argparse
import datetime as dt
import json
import urllib.parse
import urllib.request

SELECTOR = 'probe_success{job="blackbox",app="memos"}'
PLANNED = 60

def query(expr, end):
    params = urllib.parse.urlencode({'query': expr, 'time': end.timestamp()})
    with urllib.request.urlopen('http://127.0.0.1:19190/api/v1/query?' + params, timeout=15) as response:
        payload = json.load(response)
    if payload['status'] != 'success' or payload.get('warnings'):
        raise ValueError(payload.get('warnings', 'Prometheus error'))
    result = payload['data']['result']
    if len(result) != 1:
        raise ValueError('Expected exactly one time series. Check labels, retention and monitoring.')
    return result[0]

def measure(end):
    series = SELECTOR + '[5m]'
    raw = query(series, end)
    values = [float(v) for _,v in raw['values']]
    total = float(query('count_over_time('+series+')', end)['value'][1])
    good = float(query('sum_over_time('+series+')', end)['value'][1])
    if (total != len(values) or total > PLANNED or good != sum(values)
            or not set(values).issubset({0,1})):
        raise ValueError('Inconsistent samples. Check scrape settings and retry after ingestion.')
    return dict(start_exclusive=(end-dt.timedelta(minutes=5)).isoformat(), end_inclusive=end.isoformat(),
                query='sum_over_time('+series+')', planned=PLANNED, received=int(total),
                successful=int(good), failed=int(total-good), missing=PLANNED-int(total),
                sli_percent=round(100*good/PLANNED, 4), series=raw)

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('end', type=dt.datetime.fromisoformat)
    end = parser.parse_args().end
    if end.tzinfo is None or end.utcoffset()!=dt.timedelta(0):
        parser.error('Use UTC, e.g. 2026-12-24T17:30:30Z')
    if end > dt.datetime.now(dt.timezone.utc)-dt.timedelta(seconds=10):
        parser.error('Wait at least 10 seconds after the end to allow ingestion.')
    print(json.dumps(measure(end), indent=2))
