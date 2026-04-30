enum AirGrade {
  clear,
  normal,
  bad,
  critical;

  String get label => switch (this) {
    AirGrade.clear => '맑음',
    AirGrade.normal => '보통',
    AirGrade.bad => '나쁨',
    AirGrade.critical => '매우 나쁨',
  };

  String get kernelState => switch (this) {
    AirGrade.clear => 'CLEAR_SKY',
    AirGrade.normal => 'NORMAL_WATCH',
    AirGrade.bad => 'MASK_REQUIRED',
    AirGrade.critical => 'SHELTER_LOCKDOWN',
  };

  String get mascotLine => switch (this) {
    AirGrade.clear => 'Operator Active / FILTER OFFLINE',
    AirGrade.normal => 'OPERATOR IDLE / SENSOR WATCH',
    AirGrade.bad => 'OPERATOR MASKED / FILTER ONLINE',
    AirGrade.critical => 'OPERATOR DOWN / ALARM LOOP',
  };

  String get recommendation => switch (this) {
    AirGrade.clear => 'VENT_OK  OUTDOOR_OK  MASK_OFF',
    AirGrade.normal => 'WATCH_ONLY  SENSITIVE_GROUP_CAUTION',
    AirGrade.bad => 'MASK_ON  WINDOW_CLOSE  FILTER_RUN',
    AirGrade.critical => 'STAY_INDOOR  PURIFIER_MAX  AVOID_EXIT',
  };

  int get severity => switch (this) {
    AirGrade.clear => 1,
    AirGrade.normal => 2,
    AirGrade.bad => 3,
    AirGrade.critical => 4,
  };
}
