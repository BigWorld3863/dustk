enum AirGrade {
  clear,
  normal,
  bad,
  critical,
  sensorError;

  String get label => switch (this) {
    AirGrade.clear => '맑음',
    AirGrade.normal => '보통',
    AirGrade.bad => '나쁨',
    AirGrade.critical => '매우 나쁨',
    AirGrade.sensorError => '알 수 없음',
  };

  String get stateLabel => switch (this) {
    AirGrade.sensorError => '측정소 점검',
    _ => label,
  };

  String get kernelState => switch (this) {
    AirGrade.clear => 'CLEAR_SKY',
    AirGrade.normal => 'NORMAL_WATCH',
    AirGrade.bad => 'MASK_REQUIRED',
    AirGrade.critical => 'SHELTER_LOCKDOWN',
    AirGrade.sensorError => 'SENSOR_ERROR',
  };

  String get mascotLine => switch (this) {
    AirGrade.clear => 'OPERATOR=ACTIVE',
    AirGrade.normal => 'OPERATOR=IDLE',
    AirGrade.bad => 'OPERATOR=MASKED',
    AirGrade.critical => 'OPERATOR=DOWN',
    AirGrade.sensorError => 'OPERATOR=UNKNOWN',
  };

  String get recommendation => switch (this) {
    AirGrade.clear => 'ALL_GOOD\n마스크_OFF',
    AirGrade.normal => 'NOT_BAD  민감군_주의\n마스크_OFF',
    AirGrade.bad => '공기청정기_가동  외출_주의\n마스크_ON',
    AirGrade.critical => '공기청정기_출력_최대  외출_비권장\n마스크_ON',
    AirGrade.sensorError => '???',
  };

  int get severity => switch (this) {
    AirGrade.clear => 1,
    AirGrade.normal => 2,
    AirGrade.bad => 3,
    AirGrade.critical => 4,
    AirGrade.sensorError => 5,
  };
}
