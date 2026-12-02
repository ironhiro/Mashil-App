# 앱 쪽 R8 규칙. Flutter Gradle 플러그인이 이 파일이 있으면 release 의 proguardFiles 에 저절로 더한다.

# 광고 SDK(play-services-ads-api)가 끌어오는 work-runtime 2.7.0 은 room-runtime 2.2.5 를 쓴다.
# 그 Room 의 소비자 규칙은 `-keep class * extends androidx.room.RoomDatabase` 뿐이라 클래스 이름만 지키고,
# R8 전체 모드(AGP 8 부터 기본)는 리플렉션으로만 불리는 기본 생성자를 지운다.
# 그러면 Room 이 WorkDatabase_Impl 을 newInstance() 하다가 InstantiationException 이 나서
# androidx.startup 의 WorkManagerInitializer 가 앱 시작에서 죽는다 ("Failed to create an instance of androidx.work.impl.WorkDatabase").
# 새 Room 이 싣고 있는 규칙과 같은 것을 여기서 준다.
-keep class * extends androidx.room.RoomDatabase { void <init>(); }
