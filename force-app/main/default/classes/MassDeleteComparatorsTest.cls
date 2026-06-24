@isTest
private class MassDeleteComparatorsTest {

    @isTest
    static void testFieldInfoComparator_AGreaterThanB() {
        MassDeleteComparators.FieldInfoComparator comp = new MassDeleteComparators.FieldInfoComparator();

        MassDeleteModels.FieldInfo a = new MassDeleteModels.FieldInfo();
        a.label = 'Zebra';
        MassDeleteModels.FieldInfo b = new MassDeleteModels.FieldInfo();
        b.label = 'Apple';

        System.assert(comp.compare(a, b) > 0, 'Zebra should sort after Apple');
    }

    @isTest
    static void testFieldInfoComparator_ALessThanB() {
        MassDeleteComparators.FieldInfoComparator comp = new MassDeleteComparators.FieldInfoComparator();

        MassDeleteModels.FieldInfo a = new MassDeleteModels.FieldInfo();
        a.label = 'Apple';
        MassDeleteModels.FieldInfo b = new MassDeleteModels.FieldInfo();
        b.label = 'Zebra';

        System.assert(comp.compare(a, b) < 0, 'Apple should sort before Zebra');
    }

    @isTest
    static void testFieldInfoComparator_Equal() {
        MassDeleteComparators.FieldInfoComparator comp = new MassDeleteComparators.FieldInfoComparator();

        MassDeleteModels.FieldInfo a = new MassDeleteModels.FieldInfo();
        a.label = 'Same';
        MassDeleteModels.FieldInfo b = new MassDeleteModels.FieldInfo();
        b.label = 'Same';

        System.assertEquals(0, comp.compare(a, b), 'Equal labels should return 0');
    }

    @isTest
    static void testObjectInfoComparator_AGreaterThanB() {
        MassDeleteComparators.ObjectInfoComparator comp = new MassDeleteComparators.ObjectInfoComparator();

        MassDeleteModels.ObjectInfo a = new MassDeleteModels.ObjectInfo();
        a.label = 'Zebra Object';
        MassDeleteModels.ObjectInfo b = new MassDeleteModels.ObjectInfo();
        b.label = 'Apple Object';

        System.assert(comp.compare(a, b) > 0, 'Zebra should sort after Apple');
    }

    @isTest
    static void testObjectInfoComparator_ALessThanB() {
        MassDeleteComparators.ObjectInfoComparator comp = new MassDeleteComparators.ObjectInfoComparator();

        MassDeleteModels.ObjectInfo a = new MassDeleteModels.ObjectInfo();
        a.label = 'Apple Object';
        MassDeleteModels.ObjectInfo b = new MassDeleteModels.ObjectInfo();
        b.label = 'Zebra Object';

        System.assert(comp.compare(a, b) < 0, 'Apple should sort before Zebra');
    }

    @isTest
    static void testObjectInfoComparator_Equal() {
        MassDeleteComparators.ObjectInfoComparator comp = new MassDeleteComparators.ObjectInfoComparator();

        MassDeleteModels.ObjectInfo a = new MassDeleteModels.ObjectInfo();
        a.label = 'Same Object';
        MassDeleteModels.ObjectInfo b = new MassDeleteModels.ObjectInfo();
        b.label = 'Same Object';

        System.assertEquals(0, comp.compare(a, b), 'Equal labels should return 0');
    }
}