package domain

import (
	"crypto/rand"
	"encoding/hex"
	"regexp"
	"strings"
	"unicode/utf8"
)

type PublicUserProfile struct {
	ID              string         `json:"id"`
	Username        string         `json:"username"`
	Email           string         `json:"email,omitempty"`
	Phone           string         `json:"phone,omitempty"`
	AvatarURL       string         `json:"avatarUrl,omitempty"`
	AuthProvider    string         `json:"authProvider"`
	DisplayName     string         `json:"displayName"`
	FriendCode      string         `json:"friendCode"`
	ActiveCourseID  string         `json:"activeCourseId"`
	TotalXP         int            `json:"totalXp"`
	WeeklyXP        int            `json:"weeklyXp"`
	LeagueTier      string         `json:"leagueTier"`
	StreakDays      int            `json:"streakDays"`
	LastActiveDay   int64          `json:"lastActiveDay"`
	Hearts                   int            `json:"hearts"`
	Gems                     int            `json:"gems"`
	StreakFreezes            int            `json:"streakFreezes"`
	DoubleXPUntilMs          int64          `json:"doubleXpUntilMs"`
	LastFreeHeartRecoveryDay int64          `json:"lastFreeHeartRecoveryDay"`
	LessonProgress           map[string]int `json:"lessonProgress"`
	TimedBest                map[string]int `json:"timedBestScores"`
	Mistakes                 []MistakeDTO   `json:"mistakes"`
	DailyQuests              []QuestDTO     `json:"dailyQuests"`
}

type MistakeDTO struct {
	MistakeKey      string `json:"mistakeKey"`
	CourseID        string `json:"courseId"`
	PromptFa        string `json:"promptFa"`
	TargetText      string `json:"targetText"`
	CorrectAnswer   string `json:"correctAnswer"`
	UserWrongAnswer string `json:"userWrongAnswer"`
	GrammarTipFa    string `json:"grammarTipFa"`
	CreatedAtMs     int64  `json:"createdAtMs"`
}

type QuestDTO struct {
	QuestID      string `json:"questId"`
	DateKey      int64  `json:"dateKey"`
	TitleFa      string `json:"titleFa"`
	SubtitleFa   string `json:"subtitleFa"`
	TargetCount  int    `json:"targetCount"`
	CurrentCount int    `json:"currentCount"`
	RewardGems   int    `json:"rewardGems"`
	Claimed      bool   `json:"claimed"`
}

type LeaderboardEntry struct {
	UserID         string `json:"userId"`
	DisplayName    string `json:"displayName"`
	FriendCode     string `json:"friendCode"`
	WeeklyXP       int    `json:"weeklyXp"`
	TotalXP        int    `json:"totalXp"`
	StreakDays     int    `json:"streakDays"`
	LeagueTier     string `json:"leagueTier"`
	ActiveCourseID string `json:"activeCourseId"`
	IsFriend       bool   `json:"isFriend"`
	IsCurrentUser  bool   `json:"isCurrentUser"`
}

type AuthResult struct {
	Token     string            `json:"token"`
	Profile   PublicUserProfile `json:"profile"`
	IsNewUser bool              `json:"isNewUser"`
}

type LessonCompleteInput struct {
	LessonID    string `json:"lessonId"`
	CourseID    string `json:"courseId"`
	EarnedXP    int    `json:"earnedXp"`
	EarnedGems  int    `json:"earnedGems"`
	IsTimedBoss bool   `json:"isTimedBoss"`
	UnitID      string `json:"unitId"`
	SecondsLeft int    `json:"secondsLeft"`
}

type ProfileSyncInput struct {
	DisplayName              string         `json:"displayName"`
	ActiveCourseID           string         `json:"activeCourseId"`
	TotalXP                  int            `json:"totalXp"`
	WeeklyXP                 int            `json:"weeklyXp"`
	StreakDays               int            `json:"streakDays"`
	LastActiveDay            int64          `json:"lastActiveDay"`
	Hearts                   int            `json:"hearts"`
	Gems                     int            `json:"gems"`
	StreakFreezes            int            `json:"streakFreezes"`
	DoubleXPUntilMs          int64          `json:"doubleXpUntilMs"`
	LastFreeHeartRecoveryDay int64          `json:"lastFreeHeartRecoveryDay"`
	LessonProgress           map[string]int `json:"lessonProgress"`
	TimedBestScores          map[string]int `json:"timedBestScores"`
	Mistakes                 []MistakeDTO   `json:"mistakes"`
	DailyQuests              []QuestDTO     `json:"dailyQuests"`
}

var UsernameRegex = regexp.MustCompile(`^[a-zA-Z0-9._-]{3,32}$`)
var AvatarPresetRegex = regexp.MustCompile(`^preset:(0[1-9]|[1-3][0-9]|40)$`)
var CustomAvatarFilenameRegex = regexp.MustCompile(`^[a-zA-Z0-9_-]+\.(jpg|png|webp)$`)
var PhoneRegex = regexp.MustCompile(`^\+?[0-9]{10,15}$`)

func IsValidAvatarPreset(id string) bool {
	return AvatarPresetRegex.MatchString(strings.TrimSpace(id))
}

func NormalizePhone(raw string) string {
	var b strings.Builder
	trimmed := strings.TrimSpace(raw)
	for idx, r := range trimmed {
		switch {
		case r == '+' && idx == 0:
			b.WriteRune('+')
		case r >= '0' && r <= '9':
			b.WriteRune(r)
		case r >= '۰' && r <= '۹':
			b.WriteRune('0' + (r - '۰'))
		case r >= '٠' && r <= '٩':
			b.WriteRune('0' + (r - '٠'))
		}
	}
	return b.String()
}

func RandomHex(numBytes int) string {
	b := make([]byte, numBytes)
	_, _ = rand.Read(b)
	return hex.EncodeToString(b)
}

func ClampString(s string, maxRunes int) string {
	s = strings.TrimSpace(s)
	if utf8.RuneCountInString(s) <= maxRunes {
		return s
	}
	runes := []rune(s)
	return string(runes[:maxRunes])
}

func ValidCourseID(id string) string {
	switch strings.ToLower(strings.TrimSpace(id)) {
	case "en", "de", "fr", "es", "zh", "ar", "ru", "tr", "hy":
		return strings.ToLower(strings.TrimSpace(id))
	default:
		return "en"
	}
}

func SanitizeUsername(raw string) string {
	raw = strings.ToLower(strings.TrimSpace(raw))
	if idx := strings.IndexByte(raw, '@'); idx > 0 {
		raw = raw[:idx]
	}
	var b strings.Builder
	for _, r := range raw {
		if (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || r == '_' || r == '.' || r == '-' {
			b.WriteRune(r)
		}
	}
	clean := b.String()
	if len(clean) < 3 {
		clean = "poland_" + RandomHex(3)
	}
	if len(clean) > 24 {
		clean = clean[:24]
	}
	return clean
}

func ComputeLeagueTier(weeklyXP int) string {
	switch {
	case weeklyXP >= 2500:
		return "DIAMOND"
	case weeklyXP >= 1950:
		return "OBSIDIAN"
	case weeklyXP >= 1500:
		return "PEARL"
	case weeklyXP >= 1150:
		return "AMETHYST"
	case weeklyXP >= 860:
		return "EMERALD"
	case weeklyXP >= 620:
		return "RUBY"
	case weeklyXP >= 420:
		return "SAPPHIRE"
	case weeklyXP >= 260:
		return "GOLD"
	case weeklyXP >= 120:
		return "SILVER"
	default:
		return "BRONZE"
	}
}
