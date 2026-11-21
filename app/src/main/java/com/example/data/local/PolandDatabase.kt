package com.example.data.local

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase

@Database(
    entities = [
        UserProfileEntity::class,
        LessonProgressEntity::class,
        UnitTimedChallengeEntity::class,
        MistakeEntity::class,
        DailyQuestEntity::class,
        SocialMemberEntity::class
    ],
    version = 1,
    exportSchema = false
)
abstract class PolandDatabase : RoomDatabase() {
    abstract fun polandDao(): PolandDao

    companion object {
        @Volatile
        private var instance: PolandDatabase? = null

        fun getInstance(context: Context): PolandDatabase {
            return instance ?: synchronized(this) {
                instance ?: Room.databaseBuilder(
                    context.applicationContext,
                    PolandDatabase::class.java,
                    "poland_lang.db"
                ).fallbackToDestructiveMigration(dropAllTables = true).build().also { instance = it }
            }
        }
    }
}
