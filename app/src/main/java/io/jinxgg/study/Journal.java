package io.jinxgg.study;

import androidx.room.*;

/** One atomic snapshot prevents a saved answer from getting ahead of its question. */
@Database(entities = Journal.Snapshot.class, version = 1, exportSchema = false)
public abstract class Journal extends RoomDatabase {
    @Entity
    public static class Snapshot {
        @PrimaryKey public int id = 1;
        public String json;
    }
    @Dao
    public interface Entries {
        @Query("SELECT json FROM Snapshot WHERE id=1") String read();
        @Insert(onConflict = OnConflictStrategy.REPLACE) void write(Snapshot row);
    }
    public abstract Entries entries();
}
