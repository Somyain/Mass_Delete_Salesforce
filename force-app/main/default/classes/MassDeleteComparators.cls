public class MassDeleteComparators {

    public class FieldInfoComparator implements Comparator<MassDeleteModels.FieldInfo> {
        public Integer compare(MassDeleteModels.FieldInfo a, MassDeleteModels.FieldInfo b) {
            return a.label.compareTo(b.label);
        }
    }

    public class ObjectInfoComparator implements Comparator<MassDeleteModels.ObjectInfo> {
        public Integer compare(MassDeleteModels.ObjectInfo a, MassDeleteModels.ObjectInfo b) {
            return a.label.compareTo(b.label);
        }
    }
}