-- =====================================================================
-- [해설] 동물병원 진료 관리 DB — 정규화한 설계
-- 스키마: 동물병원_해설
-- 실행: pgAdmin4 Query Tool에 전체 붙여넣고 F5 → Refresh → ERD로 문제 스키마와 비교
-- =====================================================================

DROP SCHEMA IF EXISTS 동물병원_해설 CASCADE;
CREATE SCHEMA 동물병원_해설;
SET search_path = 동물병원_해설;

-- 보호자 정보는 여기 "한 곳"에만 저장 (진료에서 복사하지 않음)
CREATE TABLE 보호자 (
    보호자번호  SERIAL PRIMARY KEY,
    이름        VARCHAR(50)  NOT NULL,
    전화번호    VARCHAR(20)  NOT NULL UNIQUE,
    주소        VARCHAR(200) NOT NULL
);

-- 나이 컬럼 삭제 → 생년월일로 계산
CREATE TABLE 반려동물 (
    동물번호    SERIAL PRIMARY KEY,
    보호자번호  INT          NOT NULL REFERENCES 보호자(보호자번호),
    이름        VARCHAR(50)  NOT NULL,
    종류        VARCHAR(20)  NOT NULL,
    품종        VARCHAR(50),
    생년월일    DATE         NOT NULL
);

-- '닭고기, 소고기' → 한 행에 하나씩
CREATE TABLE 반려동물_알레르기 (
    동물번호    INT          NOT NULL REFERENCES 반려동물(동물번호) ON DELETE CASCADE,
    알레르기명  VARCHAR(50)  NOT NULL,
    PRIMARY KEY (동물번호, 알레르기명)
);

CREATE TABLE 진료항목 (
    항목번호    SERIAL PRIMARY KEY,
    항목명      VARCHAR(50)  NOT NULL UNIQUE,
    금액        INT          NOT NULL CHECK (금액 >= 0)
);

-- 보호자이름/전화번호/주소, 처방약, 진료항목1~3, 총진료비 전부 제거
CREATE TABLE 진료 (
    진료번호    SERIAL PRIMARY KEY,
    동물번호    INT          NOT NULL REFERENCES 반려동물(동물번호),
    진료일      DATE         NOT NULL
);

-- 진료항목1~3 → 진료 1건당 N행 (개수 제한 없음, 가격표와 FK로 연결)
-- 적용금액: 진료 "당시" 금액. 나중에 가격표가 바뀌어도 과거 진료비가 변하지 않도록 보존
CREATE TABLE 진료상세 (
    진료번호    INT          NOT NULL REFERENCES 진료(진료번호) ON DELETE CASCADE,
    항목번호    INT          NOT NULL REFERENCES 진료항목(항목번호),
    적용금액    INT          NOT NULL CHECK (적용금액 >= 0),
    PRIMARY KEY (진료번호, 항목번호)
);

-- '항생제, 소염제, 위장약' → 한 행에 하나씩
CREATE TABLE 처방 (
    진료번호    INT          NOT NULL REFERENCES 진료(진료번호) ON DELETE CASCADE,
    약품명      VARCHAR(50)  NOT NULL,
    PRIMARY KEY (진료번호, 약품명)
);

-- 계산 가능한 값은 저장하지 않고 뷰로 제공
CREATE VIEW 반려동물_나이 AS
SELECT 동물번호, 이름, 생년월일,
       date_part('year', age(current_date, 생년월일))::int AS 나이
FROM 반려동물;

CREATE VIEW 진료비_합계 AS
SELECT 진.진료번호, 진.진료일, 동.이름 AS 동물이름,
       보.이름 AS 보호자이름, 보.전화번호 AS 보호자전화번호,
       string_agg(항.항목명, ', ' ORDER BY 항.항목번호) AS 진료내역,
       sum(상.적용금액) AS 총진료비
FROM 진료 진
JOIN 반려동물 동 ON 동.동물번호   = 진.동물번호
JOIN 보호자   보 ON 보.보호자번호 = 동.보호자번호
JOIN 진료상세 상 ON 상.진료번호   = 진.진료번호
JOIN 진료항목 항 ON 항.항목번호   = 상.항목번호
GROUP BY 진.진료번호, 진.진료일, 동.이름, 보.이름, 보.전화번호;

-- ---------------------------------------------------------------------
-- 데이터 (문제 스키마와 같은 내용, 잘못된 값은 바로잡음)
-- ---------------------------------------------------------------------
INSERT INTO 보호자 (이름, 전화번호, 주소) VALUES
 ('김민지', '010-2345-6789', '서울 강남구 테헤란로 101'),
 ('박지훈', '010-3456-7890', '서울 송파구 올림픽로 25'),
 ('최유나', '010-4567-8901', '경기 성남시 분당구 정자로 7');

INSERT INTO 반려동물 (보호자번호, 이름, 종류, 품종, 생년월일) VALUES
 (1, '초코', '강아지', '푸들',         '2020-03-15'),
 (1, '나비', '고양이', '코리안숏헤어', '2022-01-05'),
 (2, '몽이', '강아지', '말티즈',       '2019-12-10'),
 (3, '보리', '강아지', '시바견',       '2021-07-22');

INSERT INTO 반려동물_알레르기 VALUES
 (1, '닭고기'), (1, '소고기'), (3, '연어'),
 (4, '닭고기'), (4, '밀가루'), (4, '옥수수');

INSERT INTO 진료항목 (항목명, 금액) VALUES
 ('기본진료', 15000), ('예방접종', 30000), ('혈액검사', 50000),
 ('엑스레이', 40000), ('피부검사', 35000), ('스케일링', 120000);

INSERT INTO 진료 (동물번호, 진료일) VALUES
 (1, '2026-10-03'), (2, '2026-10-15'), (3, '2026-11-02'),
 (4, '2026-11-18'), (1, '2026-11-30');

INSERT INTO 진료상세 (진료번호, 항목번호, 적용금액) VALUES
 (1, 1, 15000), (1, 5, 35000),
 (2, 1, 15000), (2, 2, 30000),
 (3, 1, 15000), (3, 4, 40000),
 (4, 1, 15000), (4, 3, 50000), (4, 4, 40000), (4, 5, 35000),   -- 4개 항목도 문제없음
 (5, 1, 15000), (5, 6, 120000);

INSERT INTO 처방 VALUES
 (1, '항히스타민제'), (1, '피부연고'), (3, '소염제'),
 (4, '항생제'), (4, '소염제'), (4, '위장약');
