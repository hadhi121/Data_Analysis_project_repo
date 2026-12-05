CREATE TABLE CovidDeaths (
    iso_code VARCHAR(10),
    continent VARCHAR(50),
    LOCATION VARCHAR(100),
    population BIGINT,
    date DATE,
    total_cases BIGINT,
    new_cases BIGINT,
    new_cases_smoothed DOUBLE PRECISION,
    total_deaths BIGINT,
    new_deaths BIGINT,
    new_deaths_smoothed DOUBLE PRECISION,
    total_cases_per_million DOUBLE PRECISION,
    new_cases_per_million DOUBLE PRECISION,
    new_cases_smoothed_per_million DOUBLE PRECISION,
    total_deaths_per_million DOUBLE PRECISION,
    new_deaths_per_million DOUBLE PRECISION,
    new_deaths_smoothed_per_million DOUBLE PRECISION,
    reproduction_rate DOUBLE PRECISION,
    icu_patients BIGINT,
    icu_patients_per_million DOUBLE PRECISION,
    hosp_patients BIGINT,
    hosp_patients_per_million DOUBLE PRECISION,
    weekly_icu_admissions DOUBLE PRECISION,
    weekly_icu_admissions_per_million DOUBLE PRECISION,
    weekly_hosp_admissions DOUBLE PRECISION,
    weekly_hosp_admissions_per_million DOUBLE PRECISION
);


CREATE TABLE CovidVaccinations (
    iso_code VARCHAR(10),
    continent VARCHAR(50),
    LOCATION VARCHAR(100),
    date DATE,
    new_tests BIGINT,
    total_tests BIGINT,
    total_tests_per_thousand DOUBLE PRECISION,
    new_tests_per_thousand DOUBLE PRECISION,
    new_tests_smoothed DOUBLE PRECISION,
    new_tests_smoothed_per_thousand DOUBLE PRECISION,
    positive_rate DOUBLE PRECISION,
    tests_per_case DOUBLE PRECISION,
    tests_units VARCHAR(50),
    total_vaccinations BIGINT,
    people_vaccinated BIGINT,
    people_fully_vaccinated BIGINT,
    new_vaccinations BIGINT,
    new_vaccinations_smoothed BIGINT,
    total_vaccinations_per_hundred DOUBLE PRECISION,
    people_vaccinated_per_hundred DOUBLE PRECISION,
    people_fully_vaccinated_per_hundred DOUBLE PRECISION,
    new_vaccinations_smoothed_per_million DOUBLE PRECISION,
    stringency_index DOUBLE PRECISION,
    population_density DOUBLE PRECISION,
    median_age DOUBLE PRECISION,
    aged_65_older DOUBLE PRECISION,
    aged_70_older DOUBLE PRECISION,
    gdp_per_capita DOUBLE PRECISION,
    extreme_poverty DOUBLE PRECISION,
    cardiovasc_death_rate DOUBLE PRECISION,
    diabetes_prevalence DOUBLE PRECISION,
    female_smokers DOUBLE PRECISION,
    male_smokers DOUBLE PRECISION,
    handwashing_facilities DOUBLE PRECISION,
    hospital_beds_per_thousand DOUBLE PRECISION,
    life_expectancy DOUBLE PRECISION,
    human_development_index DOUBLE PRECISION
);

SELECT * FROM CovidDeaths ;

SELECT * FROM CovidVaccinations ;

-- Select Data that we are going to be using

SELECT LOCATION, date , total_cases , new_cases , total_deaths , population FROM public.coviddeaths ORDER BY 1 , 2

-- Looking at Total Cases vs Total Deaths

SELECT
    LOCATION,
    date,
    total_cases,
    total_deaths,
    (CAST(TOTAL_DEATHS AS NUMERIC) / TOTAL_CASES) * 100 AS Death_Percentage
FROM public.coviddeaths
WHERE continent IS NOT NULL
ORDER BY 1, 2;

-- Total Cases vs Population

SELECT LOCATION, date , total_cases , Population , (CAST(total_cases AS NUMERIC) / population) * 100 AS Population_Infected_Percentage FROM public.coviddeaths ORDER BY 1 , 2;

-- Countries with Highest Infection Rate compared to Population

SELECT
    LOCATION,
    population,
    MAX(total_cases) AS highest_infection_count,
    MAX((total_cases / CAST(population AS NUMERIC))) * 100
     AS Population_Infected_Percentage
FROM public.coviddeaths
WHERE continent IS NOT NULL
AND total_cases IS NOT NULL
GROUP BY LOCATION, population
ORDER BY Population_Infected_Percentage DESC;

-- Showing Continents With Highest Death Count

SELECT
    continent,
    MAX(CAST(total_deaths AS NUMERIC)) AS Total_Death_count
FROM public.coviddeaths
WHERE continent IS NOT NULL AND total_deaths IS NOT NULL
GROUP BY continent
ORDER BY Total_Death_count DESC;

-- GLOBAL NUMBERS

SELECT
    date,
    SUM(new_cases) AS total_cases,
    SUM(CAST(new_deaths AS NUMERIC)) AS total_deaths,
    SUM(CAST(new_deaths AS NUMERIC)) / sum(new_cases) * 100 AS Death_Percentage
FROM public.coviddeaths
WHERE continent IS NOT NULL
    AND total_cases IS NOT NULL
    AND total_deaths IS NOT NULL
GROUP BY date
ORDER BY 1, 2;

-- JOIN
-- Total population vs Total Vaccinations 

SELECT cd.continent , cd.location , cd.date , cd.population , cv.new_vaccinations , 
sum(CAST(cv.new_vaccinations AS NUMERIC)) OVER(PARTITION BY cd.location ORDER BY cd.location , cd.date) AS Rolling_People_Vacccinated

FROM public.coviddeaths cd JOIN public.covidvaccinations cv
ON cd.location = cv.location AND cd.date = cv.date
WHERE cd.continent IS NOT NULL
ORDER BY  2 , 3

-- USING CTE
WITH PopvsVac (continent , LOCATION , date , population , new_vaccinations , Rolling_People_Vaccinated)
AS
(
SELECT cd.continent , cd.location , cd.date , cd.population , cv.new_vaccinations , 
sum(CAST(cv.new_vaccinations AS NUMERIC)) OVER(PARTITION BY cd.location ORDER BY cd.location , cd.date) AS Rolling_People_Vacccinated

FROM public.coviddeaths cd JOIN public.covidvaccinations cv
ON cd.location = cv.location AND cd.date = cv.date
WHERE cd.continent IS NOT NULL
)
SELECT * , (Rolling_People_Vaccinated/Population)*100 FROM PopvsVac

-- TEMP TABLE

CREATE TEMP TABLE PercentPopulationVaccinated
(
    continent VARCHAR(255),
    LOCATION VARCHAR(255),
    date DATE,
    population NUMERIC,
    new_vaccinations NUMERIC,
    RollingPeopleVaccinated NUMERIC
);

INSERT INTO PercentPopulationVaccinated

SELECT
    cd.continent,
    cd.location,
    cd.date,
    cd.population,
    cv.new_vaccinations,
    SUM(CAST(cv.new_vaccinations AS NUMERIC))
        OVER (PARTITION BY cd.location ORDER BY cd.location , cd.date)
        AS RollingPeopleVaccinated

FROM public.coviddeaths cd
JOIN public.covidvaccinations cv
    ON cd.location = cv.location
    AND cd.date = cv.date

WHERE cd.continent IS NOT NULL;


SELECT *,
    (RollingPeopleVaccinated / population) * 100
    AS PercentPopulationVaccinated
FROM PercentPopulationVaccinated;

-- Creating view to store data for later visualizations

CREATE VIEW PercentPopulationVaccinated AS
SELECT 
    cd.continent,
    cd.location,
    cd.date,
    cd.population,
    cv.new_vaccinations,
    SUM(CAST(cv.new_vaccinations AS NUMERIC))
        OVER (PARTITION BY cd.location ORDER BY cd.date)
        AS RollingPeopleVaccinated

FROM public.coviddeaths cd
JOIN public.covidvaccinations cv
    ON cd.location = cv.location
    AND cd.date = cv.date

WHERE cd.continent IS NOT NULL;
