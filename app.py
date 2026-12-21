# -*- coding: utf-8 -*-
"""온누리치과의원 미니앱 · 예약 현황 신호등 집계용 백엔드

피클 미니앱은 외부 인터넷에 직접 fetch 할 수 없어서,
Apps Script 웹 앱(익명 JSON: 요일×시간대 건수·상태만)을 서버에서 대신 받아옵니다.
성함·전화번호·진료내용·메모 등 개인정보는 다루지 않습니다.
"""
import time

import requests
from flask import Flask, jsonify

APP_SCRIPT_URL = "https://script.google.com/macros/s/AKfycbzo5-UOD6GqKrDBOiIMRN56WzxkMR8PCz4-TTjUUt84K3xem8MiA16L-ik7rZTASaP9/exec"

app = Flask(__name__)


def fetch_traffic():
    try:
        r = requests.get(APP_SCRIPT_URL, params={"_": int(time.time() * 1000)}, timeout=8)
        r.raise_for_status()
        data = r.json()
        if not isinstance(data, dict) or not data.get("ok") or not data.get("cells"):
            return None
        return data
    except Exception:
        return None


@app.get("/api/traffic")
def traffic():
    data = fetch_traffic()
    if not data:
        return jsonify(ok=False, error="unavailable"), 502
    return jsonify(data)


@app.get("/api/load")
def load():
    # 앱이 미니앱을 열 때 부르는 경로. 매번 바뀌는 updatedAt 은 넣지 않는다.
    data = fetch_traffic()
    if not data:
        return jsonify(ok=False)
    return jsonify({
        "ok": True,
        "days": data.get("days"),
        "slots": data.get("slots"),
        "cells": data.get("cells"),
        "nextWeek": data.get("nextWeek"),
    })
